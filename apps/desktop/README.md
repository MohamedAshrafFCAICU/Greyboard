# Greyboard Protected Desktop Client

Lightweight Electron wrapper for **Greyboard LMS Live Sessions** that adds OS-level screen-recording protection impossible in a standard web browser.

## Protection Features
1. **OS Black-Screen Capture Protection (`setContentProtection(true)`):**
   - Uses Windows `WDA_EXCLUDEFROMCAPTURE` and macOS `NSWindow.sharingType = .none`.
   - External screen recorders (**OBS, Xbox Game Bar, Bandicam, Discord screen share, Snipping Tool**) record a completely black window.
2. **Real-Time Screen Recorder Process Scanner:**
   - Scans running processes every 3 seconds during active live sessions (`obs64`, `obs32`, `bandicam`, `camtasia`, `sharex`, `gamebar`, `snagit`, `fraps`, `ffmpeg`, etc.).
   - Immediately disconnects Jitsi, blanks the screen, and reports a `ScreenRecorderDetected` violation to the Greyboard backend (notifying the instructor).
3. **Strict Anti-Recording Mode Support:**
   - Injects `window.greyboardDesktop` (`X-Greyboard-Client: ElectronDesktop`) so students can join courses with **Strict Anti-Recording Mode** enabled.
   - Registers the `greyboard://` deep link so clicking **"Open in Greyboard Desktop App"** from Chrome opens the meeting directly inside this protected client.

## Run Locally
```bash
cd apps/desktop
npm install
npm start
```

To point at local Angular dev server instead of production (`https://greyboard.runasp.net`):
```powershell
$env:GREYBOARD_URL="http://localhost:4200"
npm start
```
