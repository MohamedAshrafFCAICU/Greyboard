import { Injectable } from '@angular/core';

const STORAGE_KEY = 'greyboard_device_id_v1';
const IDB_NAME = 'greyboard_device_identity';
const IDB_STORE = 'kv';
const IDB_KEY = 'device_id_v1';

@Injectable({
  providedIn: 'root'
})
export class DeviceIdentityService {
  private cachedDeviceId: string | null = null;
  private cachedDeviceName: string | null = null;

  constructor() {
    this.hydrateFromIndexedDb();
  }

  isProtectedDesktop(): boolean {
    return typeof window !== 'undefined' && Boolean(window.greyboardDesktop?.isProtectedDesktop);
  }

  getClientPlatform(): 'ElectronDesktop' | 'Web' {
    return this.isProtectedDesktop() ? 'ElectronDesktop' : 'Web';
  }

  getDeviceId(): string {
    if (typeof window !== 'undefined' && window.greyboardDesktop?.deviceId) {
      return window.greyboardDesktop.deviceId;
    }

    if (this.cachedDeviceId) {
      return this.cachedDeviceId;
    }

    const stored = this.readLocalStorage(STORAGE_KEY);
    if (stored) {
      this.cachedDeviceId = stored;
      this.writeIndexedDb(stored);
      return stored;
    }

    const fingerprint = this.computeBrowserHardwareFingerprint();
    const randomPart = this.generateRandomHex(24);
    const created = `web-${fingerprint}-${randomPart}`;

    this.cachedDeviceId = created;
    this.writeLocalStorage(STORAGE_KEY, created);
    this.writeIndexedDb(created);

    return created;
  }

  getDeviceName(): string {
    if (typeof window !== 'undefined' && window.greyboardDesktop?.deviceName) {
      return window.greyboardDesktop.deviceName;
    }

    if (this.cachedDeviceName) {
      return this.cachedDeviceName;
    }

    const ua = typeof navigator !== 'undefined' ? navigator.userAgent : '';
    const browser = this.detectBrowser(ua);
    const os = this.detectOs(ua);
    this.cachedDeviceName = `${browser} on ${os}`;
    return this.cachedDeviceName;
  }

  private detectBrowser(ua: string): string {
    if (/Edg\//i.test(ua)) return 'Edge';
    if (/OPR\/|Opera/i.test(ua)) return 'Opera';
    if (/Firefox\//i.test(ua)) return 'Firefox';
    if (/Chrome\//i.test(ua) && !/Edg\//i.test(ua)) return 'Chrome';
    if (/Safari\//i.test(ua) && !/Chrome\//i.test(ua)) return 'Safari';
    return 'Web Browser';
  }

  private detectOs(ua: string): string {
    if (/Windows/i.test(ua)) return 'Windows';
    if (/Android/i.test(ua)) return 'Android';
    if (/iPhone|iPad|iPod/i.test(ua)) return 'iOS';
    if (/Mac OS X|Macintosh/i.test(ua)) return 'macOS';
    if (/Linux/i.test(ua)) return 'Linux';
    return 'Unknown OS';
  }

  private computeBrowserHardwareFingerprint(): string {
    if (typeof window === 'undefined' || typeof navigator === 'undefined') {
      return 'ssr0000000000000';
    }

    const parts: string[] = [
      navigator.platform || '',
      navigator.language || '',
      String(navigator.hardwareConcurrency || ''),
      String((navigator as unknown as { deviceMemory?: number }).deviceMemory || ''),
      String(window.screen?.width || ''),
      String(window.screen?.height || ''),
      String(window.screen?.colorDepth || ''),
      String(window.devicePixelRatio || ''),
      Intl.DateTimeFormat().resolvedOptions().timeZone || '',
      this.getWebGlRenderer()
    ];

    return this.fnv1a128Hex(parts.join('|')).slice(0, 16);
  }

  private getWebGlRenderer(): string {
    try {
      const canvas = document.createElement('canvas');
      const gl = (canvas.getContext('webgl') || canvas.getContext('experimental-webgl')) as WebGLRenderingContext | null;
      if (!gl) return '';
      const debugInfo = gl.getExtension('WEBGL_debug_renderer_info');
      if (!debugInfo) return '';
      const vendor = String(gl.getParameter(debugInfo.UNMASKED_VENDOR_WEBGL) || '');
      const renderer = String(gl.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL) || '');
      return `${vendor}:${renderer}`;
    } catch {
      return '';
    }
  }

  private fnv1a128Hex(input: string): string {
    let h1 = 0x811c9dc5;
    let h2 = 0x01000193;
    for (let i = 0; i < input.length; i++) {
      const c = input.charCodeAt(i);
      h1 ^= c;
      h1 = Math.imul(h1, 0x01000193);
      h2 ^= (c + i) & 0xff;
      h2 = Math.imul(h2, 0x85ebca6b);
    }
    return (h1 >>> 0).toString(16).padStart(8, '0') + (h2 >>> 0).toString(16).padStart(8, '0');
  }

  private generateRandomHex(length: number): string {
    try {
      if (typeof crypto !== 'undefined' && typeof crypto.getRandomValues === 'function') {
        const bytes = new Uint8Array(Math.ceil(length / 2));
        crypto.getRandomValues(bytes);
        return Array.from(bytes, b => b.toString(16).padStart(2, '0')).join('').slice(0, length);
      }
    } catch {
      // Fallback below
    }
    return Math.random().toString(16).slice(2).padEnd(length, '0').slice(0, length);
  }

  private readLocalStorage(key: string): string | null {
    try {
      return localStorage.getItem(key);
    } catch {
      return null;
    }
  }

  private writeLocalStorage(key: string, value: string): void {
    try {
      localStorage.setItem(key, value);
    } catch {
      // Ignore storage quota / private mode errors
    }
  }

  private hydrateFromIndexedDb(): void {
    if (typeof indexedDB === 'undefined' || this.isProtectedDesktop()) return;

    try {
      const request = indexedDB.open(IDB_NAME, 1);
      request.onupgradeneeded = () => {
        const db = request.result;
        if (!db.objectStoreNames.contains(IDB_STORE)) {
          db.createObjectStore(IDB_STORE);
        }
      };
      request.onsuccess = () => {
        const db = request.result;
        const tx = db.transaction(IDB_STORE, 'readonly');
        const store = tx.objectStore(IDB_STORE);
        const getReq = store.get(IDB_KEY);
        getReq.onsuccess = () => {
          const idbVal = typeof getReq.result === 'string' ? getReq.result : null;
          const localVal = this.readLocalStorage(STORAGE_KEY);
          if (idbVal && !localVal) {
            this.cachedDeviceId = idbVal;
            this.writeLocalStorage(STORAGE_KEY, idbVal);
          } else if (localVal && !idbVal) {
            this.writeIndexedDb(localVal);
          }
        };
      };
    } catch {
      // Ignore IndexedDB unavailability
    }
  }

  private writeIndexedDb(value: string): void {
    if (typeof indexedDB === 'undefined' || this.isProtectedDesktop()) return;

    try {
      const request = indexedDB.open(IDB_NAME, 1);
      request.onupgradeneeded = () => {
        const db = request.result;
        if (!db.objectStoreNames.contains(IDB_STORE)) {
          db.createObjectStore(IDB_STORE);
        }
      };
      request.onsuccess = () => {
        const db = request.result;
        const tx = db.transaction(IDB_STORE, 'readwrite');
        tx.objectStore(IDB_STORE).put(value, IDB_KEY);
      };
    } catch {
      // Ignore IndexedDB unavailability
    }
  }
}
