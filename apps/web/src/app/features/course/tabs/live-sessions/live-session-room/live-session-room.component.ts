import {
  Component, OnInit, OnDestroy, AfterViewInit, ViewChild, ElementRef,
  inject, signal, NgZone, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { LiveSessionApiService } from '../../../api/live-session-api.service';
import { JoinLiveSessionResponse, ReportLiveSessionViolationRequest } from '../../../models/live-session.model';

const VIRTUAL_CAMERA_KEYWORDS = ['obs', 'manycam', 'snap camera', 'splitcam', 'xsplit', 'camtwist', 'virtual camera'];

@Component({
  selector: 'app-live-session-room',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './live-session-room.component.html',
  styleUrl: './live-session-room.component.css'
})
export class LiveSessionRoomComponent implements OnInit, AfterViewInit, OnDestroy {
  @ViewChild('jitsiHost') jitsiHost?: ElementRef<HTMLDivElement>;
  @ViewChild('roomWrapper') roomWrapper?: ElementRef<HTMLDivElement>;
  @ViewChild('watermarkEl') watermarkEl?: ElementRef<HTMLDivElement>;

  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly api = inject(LiveSessionApiService);
  private readonly ngZone = inject(NgZone);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  sessionId = '';

  loading = signal(true);
  error = signal('');
  blockedReason = signal('');
  rejoining = signal(false);
  joinInfo = signal<JoinLiveSessionResponse | null>(null);
  isDesktopApp = signal(false);

  // Floating watermark state
  watermarkTop = signal(18);
  watermarkLeft = signal(12);
  watermarkClock = signal('');

  // Instructor local recording state
  isRecording = signal(false);
  recordingElapsed = signal('00:00');
  recordingNotice = signal('');

  private mediaRecorder: MediaRecorder | null = null;
  private recordedChunks: Blob[] = [];
  private displayStream: MediaStream | null = null;
  private micStream: MediaStream | null = null;
  private audioCtx: AudioContext | null = null;
  private recordingTimer: ReturnType<typeof setInterval> | null = null;
  private recordingStartedAt = 0;
  private noticeClearTimer: ReturnType<typeof setTimeout> | null = null;

  private jitsiApi: any = null;
  private watermarkMoveTimer: ReturnType<typeof setInterval> | null = null;
  private watermarkWatchdogTimer: ReturnType<typeof setInterval> | null = null;
  private watermarkObserver: MutationObserver | null = null;
  private desktopUnsubscribe: (() => void) | null = null;
  private lastViolationSentAt = new Map<string, number>();

  private readonly contextMenuHandler = (e: MouseEvent) => {
    const info = this.joinInfo();
    if (info && !info.isModerator) {
      e.preventDefault();
    }
  };

  private readonly keydownHandler = (e: KeyboardEvent) => {
    const info = this.joinInfo();
    if (!info || info.isModerator || this.blockedReason()) return;

    const key = e.key?.toLowerCase() ?? '';
    const isPrintScreen = key === 'printscreen';
    const isDevTools = key === 'f12' || (e.ctrlKey && e.shiftKey && (key === 'i' || key === 'j' || key === 'c'));
    const isScreenshotShortcut = (e.ctrlKey && e.shiftKey && key === 's') || (e.metaKey && e.shiftKey && (key === '3' || key === '4' || key === '5'));

    if (isPrintScreen || isScreenshotShortcut) {
      e.preventDefault();
      this.reportViolation('ScreenCaptureAttempt', `Blocked screen capture shortcut (${e.key}).`);
    } else if (isDevTools) {
      e.preventDefault();
      this.reportViolation('DevToolsOpened', `Blocked developer tools shortcut (${e.key}).`);
    }
  };

  ngOnInit(): void {
    this.isDesktopApp.set(!!window.greyboardDesktop?.isProtectedDesktop);
    this.courseId = this.route.snapshot.paramMap.get('courseId') ?? '';
    this.sessionId = this.route.snapshot.paramMap.get('sessionId') ?? '';
    this.connectToSession();
  }

  private connectToSession(): void {
    this.loading.set(true);
    this.error.set('');
    this.blockedReason.set('');
    this.cdr.markForCheck();

    this.api.joinSession(this.courseId, this.sessionId)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: (res) => {
          const info = res.data;
          if (!info) {
            this.error.set('Could not retrieve meeting credentials.');
            this.loading.set(false);
            this.cdr.markForCheck();
            return;
          }
          this.joinInfo.set(info);
          this.loading.set(false);
          this.cdr.markForCheck();

          // Attach listener BEFORE enabling the Electron scanner so immediate detections are never missed
          if (!info.isModerator) {
            this.attachStudentSecurityGuards(info);
          }

          window.greyboardDesktop?.setMeetingActive?.(true);

          setTimeout(() => this.mountJitsi(info), 50);
        },
        error: (err) => {
          this.error.set(err?.error?.message || 'Unable to join this live session.');
          this.loading.set(false);
          this.cdr.markForCheck();
        }
      });
  }

  async rejoinAfterViolation(): Promise<void> {
    if (this.rejoining()) return;
    this.rejoining.set(true);
    this.cdr.markForCheck();

    try {
      if (window.greyboardDesktop?.checkRecorders) {
        const res = await window.greyboardDesktop.checkRecorders();
        if (res?.processName) {
          this.blockedReason.set(
            `${res.processName} is still running on your computer. Please close it completely (including from the Windows system tray) and click Rejoin Session again.`
          );
          this.rejoining.set(false);
          this.cdr.markForCheck();
          return;
        }
      }

      this.lastViolationSentAt.clear();
      this.rejoining.set(false);
      this.connectToSession();
    } catch {
      this.rejoining.set(false);
      this.connectToSession();
    }
  }

  ngAfterViewInit(): void {
    // Jitsi mounts once joinSession resolves
  }

  ngOnDestroy(): void {
    this.stopRecording();
    if (this.noticeClearTimer) {
      clearTimeout(this.noticeClearTimer);
      this.noticeClearTimer = null;
    }
    this.teardownSecurity();
    this.disposeJitsi();
    window.greyboardDesktop?.setMeetingActive?.(false);
    this.destroy$.next();
    this.destroy$.complete();
  }

  private async mountJitsi(info: JoinLiveSessionResponse): Promise<void> {
    if (!this.jitsiHost?.nativeElement || this.blockedReason()) return;

    try {
      await this.loadJitsiScript(info.jitsiDomain);
    } catch {
      this.error.set(`Failed to load Jitsi Meet from ${info.jitsiDomain}. Check your internet connection.`);
      this.cdr.markForCheck();
      return;
    }

    if (!window.JitsiMeetExternalAPI || this.blockedReason()) return;

    const studentToolbar = [
      'microphone', 'camera', 'chat', 'raisehand', 'participants-pane',
      'tileview', 'fullscreen', 'hangup', 'reactions'
    ];

    const moderatorToolbar = [
      'microphone', 'camera', 'desktop', 'chat', 'raisehand', 'participants-pane',
      'tileview', 'fullscreen', 'recording', 'mute-everyone', 'security', 'settings', 'hangup', 'reactions'
    ];

    const options: any = {
      roomName: info.roomName,
      width: '100%',
      height: '100%',
      parentNode: this.jitsiHost.nativeElement,
      userInfo: {
        displayName: info.displayName,
        email: info.email
      },
      configOverwrite: {
        prejoinPageEnabled: false,
        disableDeepLinking: true,
        fileRecordingsEnabled: info.isModerator || info.allowStudentRecording,
        liveStreamingEnabled: info.isModerator,
        localRecording: {
          disable: !(info.isModerator || info.allowStudentRecording)
        },
        toolbarButtons: info.isModerator ? moderatorToolbar : studentToolbar
      },
      interfaceConfigOverwrite: {
        SHOW_JITSI_WATERMARK: false,
        SHOW_WATERMARK_FOR_GUESTS: false,
        DISABLE_JOIN_LEAVE_NOTIFICATIONS: false
      }
    };

    if (info.jwt) {
      options.jwt = info.jwt;
    }

    this.jitsiApi = new window.JitsiMeetExternalAPI(info.jitsiDomain, options);
    this.jitsiApi.addEventListener('readyToClose', () => {
      this.leaveRoom();
    });
  }

  private loadJitsiScript(domain: string): Promise<void> {
    if (window.JitsiMeetExternalAPI) {
      return Promise.resolve();
    }
    return new Promise((resolve, reject) => {
      const scriptUrl = `https://${domain}/external_api.js`;
      const existing = document.querySelector(`script[src="${scriptUrl}"]`) as HTMLScriptElement | null;
      if (existing) {
        existing.addEventListener('load', () => resolve(), { once: true });
        existing.addEventListener('error', () => reject(new Error('Jitsi script error')), { once: true });
        return;
      }

      const script = document.createElement('script');
      script.src = scriptUrl;
      script.async = true;
      script.onload = () => resolve();
      script.onerror = () => reject(new Error('Jitsi script load failed'));
      document.head.appendChild(script);
    });
  }

  private attachStudentSecurityGuards(info: JoinLiveSessionResponse): void {
    document.addEventListener('contextmenu', this.contextMenuHandler);
    document.addEventListener('keydown', this.keydownHandler, true);

    // 1. Check for OBS / Virtual Camera devices
    this.checkVirtualCameras();

    // 2. Listen for Electron Desktop OS-level screen recorder detection (OBS, GameBar, SnippingTool, Bandicam, ShareX, etc.)
    if (window.greyboardDesktop?.onRecorderDetected) {
      this.desktopUnsubscribe = window.greyboardDesktop.onRecorderDetected((payload) => {
        this.ngZone.run(() => {
          const proc = payload?.processName || 'Unknown screen recorder';
          this.enforceLockout(
            'ScreenRecorderDetected',
            `Detected running external screen recording tool: ${proc}`,
            `External screen recording software detected (${proc}). You have been removed from this live session and your instructor has been notified.`
          );
        });
      });
    }

    // Immediate synchronous IPC check on join so any already-open recorder is caught immediately
    if (window.greyboardDesktop?.checkRecorders) {
      window.greyboardDesktop.checkRecorders().then((res) => {
        if (res?.processName) {
          this.ngZone.run(() => {
            this.enforceLockout(
              'ScreenRecorderDetected',
              `Detected running external screen recording tool: ${res.processName}`,
              `External screen recording software detected (${res.processName}). You have been removed from this live session and your instructor has been notified.`
            );
          });
        }
      }).catch(() => {});
    }

    // 3. Tamper-proof moving watermark + DOM MutationObserver watchdog
    if (info.enableWatermark) {
      this.updateWatermarkPosition();
      this.watermarkMoveTimer = setInterval(() => this.updateWatermarkPosition(), 12_000);

      setTimeout(() => {
        this.setupWatermarkIntegrityWatchdog();
      }, 400);
    }
  }

  private async checkVirtualCameras(): Promise<void> {
    try {
      if (!navigator.mediaDevices?.enumerateDevices) return;
      const devices = await navigator.mediaDevices.enumerateDevices();
      const suspicious = devices.find(d =>
        d.kind === 'videoinput' &&
        VIRTUAL_CAMERA_KEYWORDS.some(kw => (d.label || '').toLowerCase().includes(kw))
      );
      if (suspicious) {
        this.reportViolation('VirtualCameraDetected', `Virtual camera device detected: ${suspicious.label}`);
      }
    } catch {
      // Ignore if media permission denied
    }
  }

  private updateWatermarkPosition(): void {
    const top = 12 + Math.floor(Math.random() * 68);  // 12%..80%
    const left = 8 + Math.floor(Math.random() * 58);  // 8%..66%
    this.watermarkTop.set(top);
    this.watermarkLeft.set(left);
    this.watermarkClock.set(new Date().toLocaleTimeString());
    this.cdr.markForCheck();
  }

  private setupWatermarkIntegrityWatchdog(): void {
    const wrapper = this.roomWrapper?.nativeElement;
    if (!wrapper) return;

    const verifyWatermarkIntact = () => {
      if (this.blockedReason()) return;
      const el = this.watermarkEl?.nativeElement;
      if (!el || !document.body.contains(el)) {
        this.enforceLockout(
          'WatermarkTampered',
          'Student removed the anti-recording watermark overlay from the page DOM.',
          'Tampering with the session watermark was detected. You have been disconnected and your instructor has been notified.'
        );
        return;
      }

      const style = window.getComputedStyle(el);
      const rect = el.getBoundingClientRect();
      const opacity = parseFloat(style.opacity || '1');
      if (
        style.display === 'none' ||
        style.visibility === 'hidden' ||
        opacity < 0.1 ||
        rect.width < 40 ||
        rect.height < 12
      ) {
        this.enforceLockout(
          'WatermarkTampered',
          `Student hid or altered the watermark overlay (display=${style.display}, visibility=${style.visibility}, opacity=${style.opacity}).`,
          'Tampering with the session watermark was detected. You have been disconnected and your instructor has been notified.'
        );
      }
    };

    this.watermarkObserver = new MutationObserver(() => verifyWatermarkIntact());
    this.watermarkObserver.observe(wrapper, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ['style', 'class', 'hidden']
    });

    this.watermarkWatchdogTimer = setInterval(verifyWatermarkIntact, 2500);
  }

  private enforceLockout(
    violationType: ReportLiveSessionViolationRequest['violationType'],
    details: string,
    userMessage: string
  ): void {
    if (this.blockedReason()) return;

    this.disposeJitsi();
    this.teardownSecurity();
    window.greyboardDesktop?.setMeetingActive?.(false);
    this.blockedReason.set(userMessage);
    this.cdr.detectChanges();

    this.reportViolation(violationType, details, true);
  }

  private reportViolation(
    violationType: ReportLiveSessionViolationRequest['violationType'],
    details: string,
    force = false
  ): void {
    const now = Date.now();
    const last = this.lastViolationSentAt.get(violationType) ?? 0;
    if (!force && now - last < 10_000) return;
    this.lastViolationSentAt.set(violationType, now);

    this.api.reportViolation(this.courseId, this.sessionId, {
      violationType,
      details,
      clientPlatform: this.api.getClientPlatform()
    }).subscribe({ error: () => {} });
  }

  private teardownSecurity(): void {
    document.removeEventListener('contextmenu', this.contextMenuHandler);
    document.removeEventListener('keydown', this.keydownHandler, true);
    if (this.watermarkMoveTimer) {
      clearInterval(this.watermarkMoveTimer);
      this.watermarkMoveTimer = null;
    }
    if (this.watermarkWatchdogTimer) {
      clearInterval(this.watermarkWatchdogTimer);
      this.watermarkWatchdogTimer = null;
    }
    if (this.watermarkObserver) {
      this.watermarkObserver.disconnect();
      this.watermarkObserver = null;
    }
    if (this.desktopUnsubscribe) {
      this.desktopUnsubscribe();
      this.desktopUnsubscribe = null;
    }
  }

  private disposeJitsi(): void {
    if (this.jitsiApi) {
      try {
        this.jitsiApi.dispose();
      } catch {
        // Ignore disposal error
      }
      this.jitsiApi = null;
    }
  }

  async startRecording(): Promise<void> {
    const info = this.joinInfo();
    if (!info?.isModerator || this.isRecording()) return;

    if (!navigator.mediaDevices?.getDisplayMedia || typeof MediaRecorder === 'undefined') {
      this.showRecordingNotice('Browser recording is not supported on this browser.');
      return;
    }

    try {
      const display = await navigator.mediaDevices.getDisplayMedia({
        video: { frameRate: { ideal: 24, max: 30 } },
        audio: true,
        selfBrowserSurface: 'include',
        surfaceSwitching: 'include'
      } as DisplayMediaStreamOptions);
      this.displayStream = display;

      // Optionally mix instructor microphone with captured tab audio so both voices are saved
      let combinedTracks: MediaStreamTrack[] = [...display.getVideoTracks()];
      try {
        const mic = await navigator.mediaDevices.getUserMedia({ audio: true, video: false });
        this.micStream = mic;

        const audioCtx = new AudioContext();
        this.audioCtx = audioCtx;
        const dest = audioCtx.createMediaStreamDestination();

        if (display.getAudioTracks().length > 0) {
          audioCtx.createMediaStreamSource(new MediaStream(display.getAudioTracks())).connect(dest);
        }
        if (mic.getAudioTracks().length > 0) {
          audioCtx.createMediaStreamSource(mic).connect(dest);
        }
        combinedTracks.push(...dest.stream.getAudioTracks());
      } catch {
        // Fallback to display audio only if microphone isn't available
        combinedTracks.push(...display.getAudioTracks());
      }

      const combinedStream = new MediaStream(combinedTracks);
      const mimeType = [
        'video/mp4;codecs=avc1.42E01E,mp4a.40.2',
        'video/mp4;codecs=avc1,mp4a.40.2',
        'video/mp4',
        'video/webm;codecs=vp9,opus',
        'video/webm;codecs=vp8,opus',
        'video/webm'
      ].find(t => MediaRecorder.isTypeSupported(t)) ?? '';

      this.recordedChunks = [];
      const recorder = mimeType
        ? new MediaRecorder(combinedStream, { mimeType, videoBitsPerSecond: 2_500_000 })
        : new MediaRecorder(combinedStream);

      recorder.ondataavailable = (ev: BlobEvent) => {
        if (ev.data && ev.data.size > 0) {
          this.recordedChunks.push(ev.data);
        }
      };

      recorder.onstop = () => {
        const durationMs = Math.max(1000, Date.now() - this.recordingStartedAt);
        const actualMime = recorder.mimeType || mimeType || 'video/webm';
        void this.saveRecordingFile(actualMime, durationMs).finally(() => {
          this.cleanupRecordingResources();
        });
      };

      // Stop gracefully if instructor clicks browser's native "Stop sharing" banner
      const videoTrack = display.getVideoTracks()[0];
      if (videoTrack) {
        videoTrack.onended = () => {
          if (this.isRecording()) {
            this.stopRecording();
          }
        };
      }

      this.mediaRecorder = recorder;
      // Call start() without a timeslice so Chromium writes a proper moov duration & seek table for MP4
      recorder.start();
      this.isRecording.set(true);
      this.recordingStartedAt = Date.now();
      this.recordingElapsed.set('00:00');
      this.recordingNotice.set('');

      this.recordingTimer = setInterval(() => {
        const sec = Math.floor((Date.now() - this.recordingStartedAt) / 1000);
        const mm = String(Math.floor(sec / 60)).padStart(2, '0');
        const ss = String(sec % 60).padStart(2, '0');
        this.recordingElapsed.set(`${mm}:${ss}`);
        this.cdr.markForCheck();
      }, 1000);

      this.cdr.markForCheck();
    } catch (err: any) {
      this.cleanupRecordingResources();
      if (err?.name !== 'NotAllowedError') {
        this.showRecordingNotice('Could not start recording. Try selecting this browser tab.');
      }
    }
  }

  stopRecording(): void {
    if (this.mediaRecorder && this.mediaRecorder.state !== 'inactive') {
      try {
        this.mediaRecorder.stop();
      } catch {
        this.cleanupRecordingResources();
      }
    } else {
      this.cleanupRecordingResources();
    }
  }

  private async saveRecordingFile(mimeType: string, durationMs: number): Promise<void> {
    if (this.recordedChunks.length === 0) return;

    const isMp4 = mimeType.toLowerCase().includes('mp4');
    let blob: Blob = new Blob(this.recordedChunks, { type: mimeType });
    if (!isMp4) {
      blob = await this.patchWebmDuration(blob, durationMs);
    }

    const rawTitle = this.joinInfo()?.title || 'greyboard-lecture';
    const safeTitle = rawTitle.replace(/[^a-z0-9\-_]+/gi, '_').replace(/^_+|_+$/g, '').slice(0, 50) || 'lecture';
    const stamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 16);
    const ext = isMp4 ? 'mp4' : 'webm';
    const filename = `${safeTitle}_${stamp}.${ext}`;

    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    setTimeout(() => URL.revokeObjectURL(url), 5000);

    this.recordedChunks = [];
    this.showRecordingNotice(`Saved ${filename}`);
  }

  /**
   * Patches EBML Segment -> Info -> Duration in a MediaRecorder WebM blob so media players
   * show the true total duration and allow seeking along the timeline.
   */
  private async patchWebmDuration(blob: Blob, durationMs: number): Promise<Blob> {
    try {
      const headerSliceLen = Math.min(blob.size, 65536);
      const headerBuf = await blob.slice(0, headerSliceLen).arrayBuffer();
      const bytes = new Uint8Array(headerBuf);

      // Locate EBML Info element ID: 0x15 0x49 0xA9 0x66
      let infoIdx = -1;
      for (let i = 0; i < bytes.length - 12; i++) {
        if (bytes[i] === 0x15 && bytes[i + 1] === 0x49 && bytes[i + 2] === 0xA9 && bytes[i + 3] === 0x66) {
          infoIdx = i;
          break;
        }
      }
      if (infoIdx === -1) return blob;

      // Read VINT size of Info element
      const sizeStart = infoIdx + 4;
      const firstByte = bytes[sizeStart];
      let vintLen = 1;
      let mask = 0x80;
      while (vintLen <= 8 && (firstByte & mask) === 0) {
        mask >>= 1;
        vintLen++;
      }
      if (vintLen > 8) return blob;

      let infoSize = firstByte & (mask - 1);
      for (let k = 1; k < vintLen; k++) {
        infoSize = infoSize * 256 + bytes[sizeStart + k];
      }
      const isUnknownSize = infoSize === Math.pow(2, 7 * vintLen) - 1;
      const infoContentStart = sizeStart + vintLen;
      const infoContentEnd = isUnknownSize ? Math.min(bytes.length, infoContentStart + 256) : Math.min(bytes.length, infoContentStart + infoSize);

      // If Duration element (0x44 0x89) already exists inside Info, patch it in-place
      for (let j = infoContentStart; j < infoContentEnd - 10; j++) {
        if (bytes[j] === 0x44 && bytes[j + 1] === 0x89) {
          const durSizeByte = bytes[j + 2];
          const dv = new DataView(headerBuf);
          if (durSizeByte === 0x84) {
            dv.setFloat32(j + 3, durationMs, false);
            return new Blob([bytes, blob.slice(headerSliceLen)], { type: blob.type });
          }
          if (durSizeByte === 0x88) {
            dv.setFloat64(j + 3, durationMs, false);
            return new Blob([bytes, blob.slice(headerSliceLen)], { type: blob.type });
          }
        }
      }

      // Otherwise insert Duration element (11 bytes: 0x44 0x89 0x88 + float64) right at start of Info payload
      const durElem = new Uint8Array(11);
      durElem[0] = 0x44;
      durElem[1] = 0x89;
      durElem[2] = 0x88;
      new DataView(durElem.buffer).setFloat64(3, durationMs, false);

      // Only update finite Info VINT if new size still fits in the same vintLen
      if (!isUnknownSize) {
        const newSize = infoSize + durElem.length;
        const maxVal = Math.pow(2, 7 * vintLen) - 2;
        if (newSize > maxVal) return blob;
        let rem = newSize;
        for (let k = vintLen - 1; k >= 0; k--) {
          bytes[sizeStart + k] = rem & 0xFF;
          rem = Math.floor(rem / 256);
        }
        bytes[sizeStart] |= mask;
      }

      const before = bytes.subarray(0, infoContentStart);
      const after = bytes.subarray(infoContentStart);
      return new Blob([before, durElem, after, blob.slice(headerSliceLen)], { type: blob.type });
    } catch {
      return blob;
    }
  }

  private cleanupRecordingResources(): void {
    if (this.recordingTimer) {
      clearInterval(this.recordingTimer);
      this.recordingTimer = null;
    }
    if (this.displayStream) {
      this.displayStream.getTracks().forEach(t => t.stop());
      this.displayStream = null;
    }
    if (this.micStream) {
      this.micStream.getTracks().forEach(t => t.stop());
      this.micStream = null;
    }
    if (this.audioCtx) {
      this.audioCtx.close().catch(() => {});
      this.audioCtx = null;
    }
    this.mediaRecorder = null;
    this.isRecording.set(false);
    this.cdr.markForCheck();
  }

  private showRecordingNotice(msg: string): void {
    this.recordingNotice.set(msg);
    this.cdr.markForCheck();
    if (this.noticeClearTimer) clearTimeout(this.noticeClearTimer);
    this.noticeClearTimer = setTimeout(() => {
      this.recordingNotice.set('');
      this.cdr.markForCheck();
    }, 6000);
  }

  getDesktopDeepLink(): string {
    const targetUrl = `${window.location.origin}/courses/${this.courseId}/live-sessions/${this.sessionId}/room`;
    return `greyboard://join?url=${encodeURIComponent(targetUrl)}`;
  }

  leaveRoom(): void {
    this.stopRecording();
    this.disposeJitsi();
    this.router.navigate(['/courses', this.courseId, 'live-sessions']);
  }
}
