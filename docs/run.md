# Try Pudge

[← Showcase](../README.md) · [99 desktop animations](../desktop/README.md) · [Architecture](architecture.md)

## Windows

**[Download Desktop Pudge for Windows](https://github.com/1s3t1s/pudge-showcase/releases/latest/download/Pudge.exe)** · [Release notes and SHA-256](https://github.com/1s3t1s/pudge-showcase/releases/latest)

Save **Pudge.exe** and double-click it. The sprites are inside the app. No installer, account, or repository download is needed. It runs offline on Windows 10 and 11 with Windows PowerShell 5.1 and .NET Framework 4.8. This build is unsigned.

### Controls

| Try this | What happens |
| --- | --- |
| Click twice, then move the pointer around | Pudge pops hearts, looks around, and reacts when you come close. |
| Drag Pudge or scroll over him | Move or resize him. Drag to any edge to hide him, then hover for a peek or click to bring him back. |
| Drag a snack onto Pudge | Offer a biscuit, matcha cake, blueberry tart, or ice cream. He grows a little after a bite. |
| Double-click a snack or drop it on the desktop | Toss a treat and watch him go after it. Drag the tray by its rim to reposition it. |
| Drag the napkin across a messy snout | Wipe away the crumbs. They also fade on their own. |
| Choose **Sleep** | Watch him pull up his blanket. Hover over his sleeping snout for a surprise. Click to wake him. |
| Choose **Focus**, then switch to your work | Start 25 minutes with a gentle nudge if you switch apps. Use **Check**, then **Done** or **Still** to start another round. |
| Right-click Pudge | Try a pillow reminder or screen knock, reset his position, or hide him. |
| Right-click his system tray icon | Bring him back, restart, exit, or toggle **Game mode**. Turn it off here to make Pudge clickable again. |

**Local settings.** Pudge remembers size, position, toolbar and snack tray placement, pet mood, sleep, and game mode in `%LOCALAPPDATA%\PudgeShowcase\desktop.json`. Exit and delete this file to reset him. Focus compares window handles and process IDs in memory. It never reads window titles or saves app activity.

### Quick Windows demo

The [source ZIP](https://github.com/1s3t1s/pudge-showcase/archive/refs/heads/main.zip) also includes a short, separate preview. Extract the folder and open [desktop/Launch-Pudge.bat](../desktop/Launch-Pudge.bat) for a blueberry tart, a nap and a 15-second focus session.

![Pudge eating, waiting for a wipe, then smiling in the short Windows preview](../media/desktop.gif)

**Space** pets or wipes. **1–3** choose actions from left to right. **Esc** closes this preview.

### Build Desktop Pudge

From the extracted repository root, run the following in Windows PowerShell. [Build.ps1](../desktop/windows/Build.ps1) uses the Windows .NET Framework compiler. The second command builds a separate test executable and briefly opens its own pet with temporary settings.

```powershell
.\desktop\windows\Build.ps1
.\desktop\windows\Build.ps1 -Check
```

The standalone app is `desktop\windows\out\Pudge.exe`.

## Browser

Extract the [source ZIP](https://github.com/1s3t1s/pudge-showcase/archive/refs/heads/main.zip). Open [web/index.html](../web/index.html) locally to play all three scenes, or open [desktop/gallery.html](../desktop/gallery.html) to browse the GIFs. No server or installation is needed.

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
