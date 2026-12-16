const { app, BrowserWindow, ipcMain, session, shell } = require('electron');
const { execFile, execFileSync } = require('child_process');
const crypto = require('crypto');
const os = require('os');
const path = require('path');

const DEFAULT_URL = (process.env.GREYBOARD_URL || 'https://greyboard.runasp.net').replace(/\/+$/, '');
const PROTOCOL = 'greyboard';

const BLOCKED_RECORDERS = [
  'obs64',
  'obs32',
  'obs',
  'streamlabs',
  'streamlabs obs',
  'streamlabs desktop',
  'gamebar',
  'xboxgamebar',
  'snippingtool',
  'screenclippinghost',
  'lightshot',
  'greenshot',
  'picpick',
  'fscapture',
  'bdcam',
  'bandicam',
  'camtasia',
  'camtasiastudio',
  'camrecorder',
  'sharex',
  'snagit',
  'snagit32',
  'snagit64',
  'snagitcapture',
  'fraps',
  'action',
  'screenrec',
  'movavi',
  'icecreamscreenrecorder',
  'ffmpeg',
  'loom',
  'screencapture'
];

let mainWindow = null;
let meetingActive = false;
let scannerTimer = null;
let cachedDeviceInfo = null;

function readWindowsMachineGuid() {
  if (process.platform !== 'win32') return '';
  try {
    const out = execFileSync(
      'reg',
      ['query', 'HKLM\\SOFTWARE\\Microsoft\\Cryptography', '/v', 'MachineGuid'],
      { windowsHide: true, timeout: 3000, encoding: 'utf8' }
    );
    const match = out.match(/MachineGuid\s+REG_SZ\s+([0-9a-fA-F-]+)/i);
    return match ? match[1].trim().toLowerCase() : '';
  } catch {
    return '';
  }
}

function getPrimaryMacAddress() {
  try {
    const ifaces = os.networkInterfaces();
    const virtualNamePattern = /(vethernet|hyper-v|vmware|virtualbox|vbox|docker|wsl|loopback|tailscale|zerotier|tap|tun|bluetooth)/i;
    const physicalMacs = [];
    const fallbackMacs = [];

    for (const [name, entries] of Object.entries(ifaces)) {
      if (!Array.isArray(entries)) continue;
      for (const entry of entries) {
        if (!entry || entry.internal) continue;
        const mac = (entry.mac || '').toLowerCase();
        if (!mac || mac === '00:00:00:00:00:00') continue;
        if (virtualNamePattern.test(name)) {
          fallbackMacs.push(mac);
        } else {
          physicalMacs.push(mac);
        }
      }
    }

    const candidates = physicalMacs.length > 0 ? physicalMacs : fallbackMacs;
    if (candidates.length === 0) return '';
    candidates.sort();
    return candidates[0];
  } catch {
    return '';
  }
}

function getDesktopDeviceInfo() {
  if (cachedDeviceInfo) return cachedDeviceInfo;

  const machineGuid = readWindowsMachineGuid();
  const primaryMac = getPrimaryMacAddress();
  const host = os.hostname() || 'UnknownPC';
  const osLabel = process.platform === 'win32'
    ? 'Windows'
    : process.platform === 'darwin'
      ? 'macOS'
      : 'Linux';

  const rawIdentity = [
    'greyboard-desktop-v1',
    machineGuid || host.toLowerCase(),
    primaryMac,
    process.platform,
    os.arch()
  ].join('|');

  const hash = crypto.createHash('sha256').update(rawIdentity).digest('hex');

  cachedDeviceInfo = {
    deviceId: `desktop-${hash.slice(0, 48)}`,
    deviceName: `Greyboard Desktop (${host} · ${osLabel})`,
    platform: 'ElectronDesktop'
  };

  return cachedDeviceInfo;
}

function extractTargetUrlFromArgv(argv) {
  const deepLink = (argv || []).find((arg) => typeof arg === 'string' && arg.startsWith(`${PROTOCOL}://`));
  if (!deepLink) return null;
  try {
    const parsed = new URL(deepLink);
    const host = (parsed.hostname || '').toLowerCase();

    // Handle external-browser SSO callback: greyboard://sso-callback?provider=Google&token=...&returnUrl=...
    if (host === 'sso-callback') {
      const token = parsed.searchParams.get('token');
      const provider = parsed.searchParams.get('provider') || 'Google';
      const returnUrl = parsed.searchParams.get('returnUrl') || '/courses';
      if (token) {
        const qs = new URLSearchParams({ token, provider, returnUrl });
        return `${DEFAULT_URL}/desktop-sso?${qs.toString()}`;
      }
      return null;
    }

    // Handle session / general deep link: greyboard://join?url=...
    const target = parsed.searchParams.get('url');
    if (target && (target.startsWith('https://') || target.startsWith('http://localhost'))) {
      return target;
    }
  } catch {
    // Ignore invalid deep link
  }
  return null;
}

function scanRunningProcesses() {
  return new Promise((resolve) => {
    const isWin = process.platform === 'win32';
    const cmd = isWin ? 'tasklist' : 'ps';
    const args = isWin ? ['/FO', 'CSV', '/NH'] : ['-eo', 'comm='];

    execFile(cmd, args, { windowsHide: true, timeout: 4000 }, (err, stdout) => {
      if (err || !stdout) {
        resolve(null);
        return;
      }

      const lines = stdout.split(/\r?\n/);
      for (const rawLine of lines) {
        const line = rawLine.trim();
        if (!line) continue;

        let procName = line;
        if (isWin) {
          const match = line.match(/^"([^"]+)"/);
          if (match) procName = match[1];
        }

        const normalized = procName.toLowerCase().replace(/\.exe$/, '');
        if (BLOCKED_RECORDERS.some((blocked) =>
          normalized === blocked ||
          normalized.startsWith(`${blocked}_`) ||
          normalized.startsWith(`${blocked} `)
        )) {
          resolve(procName);
          return;
        }
      }

      resolve(null);
    });
  });
}

function startProcessScanner() {
  if (scannerTimer) return;
  scannerTimer = setInterval(async () => {
    if (!meetingActive || !mainWindow || mainWindow.isDestroyed()) return;
    const detected = await scanRunningProcesses();
    if (detected && mainWindow && !mainWindow.isDestroyed()) {
      mainWindow.webContents.send('greyboard:recorder-detected', {
        processName: detected,
        detectedAt: new Date().toISOString()
      });
    }
  }, 1500);
}

function stopProcessScanner() {
  if (scannerTimer) {
    clearInterval(scannerTimer);
    scannerTimer = null;
  }
}

function createWindow(initialUrl) {
  mainWindow = new BrowserWindow({
    width: 1280,
    height: 820,
    title: 'Greyboard Desktop',
    icon: path.join(__dirname, 'assets', 'icon.png'),
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
      devTools: process.env.GREYBOARD_DEVTOOLS === '1'
    }
  });

  // OS-level anti-capture protection:
  // Windows: SetWindowDisplayAffinity(WDA_EXCLUDEFROMCAPTURE) -> OBS/GameBar/Discord capture a black window
  // macOS: NSWindow.sharingType = .none
  mainWindow.setContentProtection(true);

  session.defaultSession.setPermissionRequestHandler((_webContents, permission, callback) => {
    if (permission === 'media' || permission === 'notifications' || permission === 'fullscreen') {
      callback(true);
    } else {
      callback(false);
    }
  });

  mainWindow.loadURL(initialUrl || DEFAULT_URL);

  mainWindow.on('closed', () => {
    mainWindow = null;
    meetingActive = false;
  });
}

ipcMain.on('greyboard:get-device-info', (event) => {
  event.returnValue = getDesktopDeviceInfo();
});

ipcMain.handle('greyboard:open-external', async (_event, rawUrl) => {
  if (typeof rawUrl === 'string' && (rawUrl.startsWith('https://') || rawUrl.startsWith('http://localhost'))) {
    await shell.openExternal(rawUrl);
    return true;
  }
  return false;
});

ipcMain.handle('greyboard:check-recorders', async () => {
  const detected = await scanRunningProcesses();
  return { processName: detected };
});

ipcMain.on('greyboard:meeting-active', async (_event, active) => {
  meetingActive = Boolean(active);
  if (meetingActive && mainWindow && !mainWindow.isDestroyed()) {
    // Immediate check as soon as student enters the room
    const detected = await scanRunningProcesses();
    if (detected) {
      mainWindow.webContents.send('greyboard:recorder-detected', {
        processName: detected,
        detectedAt: new Date().toISOString()
      });
    }
  }
});

const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on('second-instance', (_event, argv) => {
    const deepUrl = extractTargetUrlFromArgv(argv);
    if (mainWindow) {
      if (mainWindow.isMinimized()) mainWindow.restore();
      mainWindow.focus();
      if (deepUrl) mainWindow.loadURL(deepUrl);
    }
  });

  app.whenReady().then(() => {
    if (process.defaultApp && process.argv.length >= 2) {
      app.setAsDefaultProtocolClient(PROTOCOL, process.execPath, [path.resolve(process.argv[1])]);
    } else {
      app.setAsDefaultProtocolClient(PROTOCOL);
    }

    const startUrl = extractTargetUrlFromArgv(process.argv) || DEFAULT_URL;
    createWindow(startUrl);
    startProcessScanner();
  });

  app.on('window-all-closed', () => {
    stopProcessScanner();
    if (process.platform !== 'darwin') {
      app.quit();
    }
  });
}
