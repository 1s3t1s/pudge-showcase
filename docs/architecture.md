# Architecture

[Showcase](../README.md) · [Design decisions](design.md) · [Run and test](run.md)

## The original prototype

The Windows pet owns its animation and moment-to-moment behavior. A local Node.js bridge accepts actions from the phone or web client and exposes a small status summary. Android can keep care records offline. The diagram shows roles and direction of data flow, with no deployment details.

```mermaid
flowchart LR
    A["PudgeDroid · Kotlin / Compose"] -->|pet action| B["Local bridge"]
    W["Web app · React PWA"] -->|pet action| B
    B -->|event| D["Windows · WinForms"]
    D -->|state summary| B
    B -->|status| A
    B -->|status| W
    A <-->|offline edits| C["App-local care state"]
    C -->|selected care events| B
```

- **Windows** uses PowerShell to coordinate native forms, timers, a tray menu and a layered renderer. Mood, the current animation, hunger and focus are distinct parts of state. An animation lock keeps an ambient reaction from interrupting a bite.
- **PudgeDroid** separates pet controls from care records, local reminders and optional estimates. A user edit takes precedence over later automatic evidence. Personal care state can be used independently of the desktop.
- **The PWA** provides a quick way to interact with the pet and see status. Cached presentation assets can be available when a remote action cannot complete. The original web client and Android app use a bridge for connected features.

## What runs here

```mermaid
flowchart TD
    S["Shared PNG art"] --> D["Windows Form"]
    S --> A["Android Compose canvas"]
    S --> P["Browser playground"]
    D --> T["Scene · elapsed time"]
    A --> C["Care · in-memory sample"]
    P --> M["step · local transitions"]
    M --> Q["One simulated delivery slot"]
```

Each demo runs by itself. None imports a production module, launches a service, or connects to the original pet. The shared dependency is artwork.

| Entry point | Implementation | State lifetime |
| --- | --- | --- |
| [Windows launcher](../desktop/Launch-Pudge.ps1) | [Companion.cs](../desktop/Companion.cs) renders a borderless form and advances a scene using a stopwatch. | Until the form closes |
| [Android activity](../android/app/src/main/java/demo/pudge/showcase/MainActivity.kt) | Compose renders a 512-unit room. [Care.kt](../android/app/src/main/java/demo/pudge/showcase/Care.kt) separates bedtime, estimate and correction. | Until reset or activity recreation |
| [Web playground](../web/index.html) | [room.js](../web/room.js) binds controls and sprite playback to [model.js](../web/model.js). | Until reset, switching scenes or reload |

### Drawing a frame

The pet rows use 272 × 208 cells. Idle has six frames. Other motion strips have eight. The desktop crumb sheet also contains several gaze variants. Both showcase renderers use the first six cells of its first row for the messy blink. The room atlas contains four squares, each 512 × 512. Scaling from a consistent contact point keeps Pudge on the rug as the scene resizes.

### Protecting a reaction

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Eating: berry tart
    Eating --> Crumbs: bite finishes
    Crumbs --> Smile: wipe
    Crumbs --> Idle: timeout
    Smile --> Idle
    Idle --> Focus: start
    Focus --> Check: timer or check-in
    Check --> Focus: keep going
    Check --> Smile: done
    Focus --> Smile: done
    Idle --> Tuck: sleep
    Tuck --> Sleeping
    Sleeping --> Wake: wake
    Wake --> Idle
```

One-shot animations run to completion before another action can replace them. The 15-second focus timer uses elapsed time. The browser can pause the sprite without changing the simulated clock.

### Keeping a correction

The Android and browser models store bedtime, the latest estimate and an optional edit as separate values. They display the edit when present. **Later estimate** changes only the estimate. **Use estimate** clears the edit. No phone activity, sleep signal or account is consulted.

### Demonstrating delivery

The web scene has one pending slot. When the simulated link is paused, choosing a treat fills it and disables the other choices. Reconnecting consumes the slot, increments the displayed count once and animates the chosen snack. This is a local interaction model. It makes no delivery guarantee about a real network.

## Data boundary

The examples ship with invented constants, local art and no content from a real care timeline. The browser policy blocks network connections. The Windows demo has no inbox, persistence or foreground inspection. Android has its own application ID and requests no network, sensor, health, notification or storage access. The debug build and its signing material stay outside the project.
