const { contextBridge, ipcRenderer } = require('electron');

let deviceInfo = { deviceId: '', deviceName: 'Greyboard Desktop', platform: 'ElectronDesktop' };
try {
  const resolved = ipcRenderer.sendSync('greyboard:get-device-info');
  if (resolved && resolved.deviceId) {
    deviceInfo = resolved;
  }
} catch {
  // Fallback if IPC fails
}

contextBridge.exposeInMainWorld('greyboardDesktop', {
  isProtectedDesktop: true,
  platform: 'ElectronDesktop',
  version: '1.1.0',
  deviceId: deviceInfo.deviceId,
  deviceName: deviceInfo.deviceName,
  setMeetingActive: (active) => {
    ipcRenderer.send('greyboard:meeting-active', Boolean(active));
  },
  setProtectionActive: (active) => {
    ipcRenderer.send('greyboard:meeting-active', Boolean(active));
  },
  openExternalUrl: (url) => {
    return ipcRenderer.invoke('greyboard:open-external', String(url || ''));
  },
  checkRecorders: () => {
    return ipcRenderer.invoke('greyboard:check-recorders');
  },
  onRecorderDetected: (callback) => {
    const handler = (_event, payload) => {
      try {
        callback(payload);
      } catch {
        // Ignore renderer callback errors
      }
    };
    ipcRenderer.on('greyboard:recorder-detected', handler);
    return () => ipcRenderer.removeListener('greyboard:recorder-detected', handler);
  }
});
