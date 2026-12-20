---
name: test-on-devices
description: Check a page on phones - quick WebKit and phone-viewport checks with Playwright, a real Android phone over adb, and an iPhone checklist. Use before shipping visible or interaction changes.
---

Free tools only. Do not sign up for or suggest paying for device clouds.

## 1. Quick check
`just build && node_modules/.bin/vite preview --port 4399`. First time: `bunx playwright install webkit`. Open the page in WebKit and Chromium at 390x844 with `isMobile` and `hasTouch`, screenshot, try each control by touch (tap targets at least 44px: the tokens' control sizes).

## 2. Real Android
`adb devices`, `adb reverse tcp:4399 tcp:4399`, `adb forward tcp:9222 localabstract:chrome_devtools_remote`. Open the page on the phone, attach the chrome-devtools MCP with `--browserUrl http://127.0.0.1:9222`, and record a trace (skill: `profile-perf`).

## 3. iPhone
If WebKit will not start (Fedora lacks some of its libraries), say it was not run. The WebKit run is an approximation, NOT real iOS Safari; say so in every report.
For a real or borrowed iPhone: `node_modules/.bin/vite preview --host 0.0.0.0 --port 4399` (serves to your whole network; trusted networks only) and open `http://<computer LAN IP>:4399`. Ask the person holding it to check:
- layout in portrait and landscape, nothing under the notch or home bar
- the address bar collapsing does not jump the layout
- fields do not zoom or hide behind the keyboard
- dialogs and popups open, scroll and close
- motion is smooth after scrolling and tab switching; Reduce Motion is honoured
