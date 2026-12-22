# Try Pudge

[← Showcase](../README.md) · [99 desktop animations](../desktop/README.md) · [Architecture](architecture.md)

Download the repository and keep its folders together. The demos run offline with fictional data.

## Windows

Double-click [Launch-Pudge.bat](../desktop/Launch-Pudge.bat) on Windows with Windows PowerShell 5.1 and WinForms. Drag Pudge to move him. Click to pet, share a tart or start a 15-second focus session.

![Pudge eating, waiting for a wipe, then smiling in the Windows renderer](../media/desktop.gif)

**Space** pets or wipes. **1–3** choose actions from left to right. **Esc** closes the demo.

## Browser

Open [web/index.html](../web/index.html) locally to play all three scenes, or open [desktop/gallery.html](../desktop/gallery.html) to browse the GIFs. No server or installation is needed.

![Pudge’s browser playground](../media/cover.png)

## Android

Open [android](../android/) in Android Studio. Use JDK 17, a local Gradle 8.10.2 installation and Android SDK 35. The first build may download dependencies. The demo runs on Android 8.0 or newer as `demo.pudge.showcase`.

```sh
gradle -p android :app:testDebugUnitTest :app:assembleDebug
```

In **Care**, change the time by **−15 min**, then simulate a later estimate. Your correction stays at 22:45.

![Browser preview of the Android Care interaction](../media/android.gif)

## Web

In the [browser demo](../web/index.html), select **Web**. Pause the link, choose a snack and reconnect. One snack arrives, even if you tap twice.

![Snack delivery on the simulated web link](../media/web.gif)

## Tests

Run from the repository root with Node.js 20 or later and Windows PowerShell 5.1. The Android build command above includes the native unit tests.

```powershell
node --test tests/model.test.js
powershell.exe -NoProfile -STA -File .\tests\Desktop.ps1
```
