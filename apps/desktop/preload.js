const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('greyboardDesktop', {
  isProtectedDesktop: true,
  platform: 'ElectronDesktop',
  version: '1.0.0',
  setMeetingActive: (active) => {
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
