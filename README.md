# Pocket Gremlin 0.3.0

![Godot](https://img.shields.io/badge/Godot-4.5.1-478CBF?logo=godot-engine&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Windows-0078D4?logo=windows&logoColor=white)
![Latest release](https://img.shields.io/github/v/release/Ankit70842/Pocket-Gremlin?display_name=tag)

Meet **Dewkin**, an original cloud-forest creature that quietly shares your Windows desktop. Illustrated poses, expressive eyes, petal ears and a dewdrop tail. No account, internet connection or AI API is needed to run it.

<img src="docs/images/v03-desktop.png" alt="Actual creature-only viewport" width="260">
<img src="docs/images/v03-menu.png" alt="Small six-action menu" width="266">

## Run

**[Download Pocket Gremlin v0.3.0 for Windows (ZIP)](https://github.com/Ankit70842/Pocket-Gremlin/releases/download/v0.3.0/PocketGremlin-0.3.0.zip)** · [Release notes and checksum](https://github.com/Ankit70842/Pocket-Gremlin/releases/tag/v0.3.0)

Extract the portable ZIP and double-click **Start Pocket Gremlin.cmd**. Keep the executable, resource pack and `native/bin` folder together. Windows x64 is required.

Run one copy at a time; use the tray menu to save and quit.

## A little company, very little interface

Only the creature appears at launch. Click it for **Feed, Pet, Play, Dress up, Focus and More**. Drag to move it; right-click opens preferences. Escape closes open controls. No permanent dashboard, XP bar or toolbar.

- **Chill Mode**, in More, holds hunger and joy steady and suppresses chatter. Dewkin still naps, wanders and reacts; feeding, play and earned progress remain available. Normal care is preserved when Chill Mode is off.
- It blinks, looks around, sits, stretches, hops, sleeps, wakes and wanders with acceleration and braking. Pickup, falling and landing have distinct poses. Focus makes it sit quietly. Rested naps can end naturally.
- Feed cookies, berries, soup or suspicious broccoli. Cookies are its favorite; the cardboard box is its favorite low-energy toy. Bat the ball, tease with a feather, tap the box or try the optional 20-second star-catching game.
- Pet enables a brief mouse-stroking mode. Interaction rewards have cooldowns. There is no death or offline need decay.
- Dress up keeps the original outfits and earned scarf, crown and cape. Three color tints and three illustrated life stages are available. New forms need confirmation: Growing requires 60 XP / 15 friendship; Evolved requires 180 XP / 45 friendship. Return to any earned form whenever you like. Shared active time also earns modest friendship and XP, so constant attention is unnecessary.
- Focus has custom 1–180 minute sessions and 1–60 minute breaks, pause, reset, stop and local statistics. Dismiss its separate timer without stopping it.

<img src="docs/images/v03-expressions.png" alt="Actual Godot renders of three stages and expressive poses" width="800">
<img src="docs/images/v03-wardrobe.png" alt="Compact wardrobe" width="360">
<img src="docs/images/v03-evolution.png" alt="Evolution previews and reversible earned forms" width="400">

## Windows preferences

More contains status and advanced controls: sound (muted initially), volume, thought bubbles, wandering, antics, animation, reduced motion, pause, size, movement speed, always on top, shaped click-through, backdrop, monitor selection, nap, tray and confirmed reset. Windows startup is explicitly opt-in.

The small native bridge applies toolwindow styling, reads DPI and hides/restores the actual window. Commands are restricted to its launching parent process; it exits after each command and is not a background service. The tray provides Show, Preferences, Pause and Save and quit. No global activity tracking, microphone, analytics or online services are used.

## Saves and upgrades

Progress is local at `%APPDATA%/Godot/app_userdata/Pocket Gremlin/companion.json`. It saves every 30 seconds and on Quit. The previous valid save is retained as `.bak`; v1/v2 migration first preserves `.v1-backup` / `.v2-backup`. Needs, XP, friendship, outfits, statistics, preferences and position remain. Evolution is never forced during migration. A resumed timer starts paused. Confirmed reset archives progress and keeps preferences. Future-version saves are not replaced. Use v0.3 after upgrading; older builds cannot understand all v3 fields.

## Develop and build

Local build outputs are `build/PocketGremlin-0.3.0/` and `build/PocketGremlin-0.3.0.zip`. The root **Start Pocket Gremlin.cmd** runs current source using the local Godot engine.

Godot **4.5.1**, GDScript and Windows APIs; no third-party gameplay dependencies. Open `project.godot` in Godot and press F5, or set `GODOT_EXE` to your executable. The native helper requires MinGW GCC only when rebuilding it:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_bridge.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -Capture
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1
```

Scripts use the portable editor in `.tools/godot/` by default; verification and packaging accept explicit executable parameters. Packaging requires the compiled bridge, exports a PCK, checks startup and bundles the runtime and license notices. It prefers the official release executable at `.tools/godot-release/windows_release_x86_64.exe`, falling back to the editor. Optional `python scripts/fetch_release_runtime.py` retrieves only that entry from the official pinned archive using bounded range downloads. Provenance and the computed digest are in [release-runtime-source.json](docs/release-runtime-source.json). Downloaded tools, saves and builds are ignored by Git.

`pet_state.gd` holds the simulation, `save_store.gd` validates/migrates saves, `behavior.gd` chooses reactions, `atlas_animation.gd` and `creature.gd` render cached illustrated frames, and `room_ui.gd` exposes on-demand controls. Existing care, progression, focus and toy systems remain behind the compact interface.

## Verification and limits

Essential state, save, evolution, motion, behavior, toy, desktop and integrated UI checks pass. Native viewport captures also verify popup layout and bounds, Win32 toolwindow visibility and tray hide/restore. See [verification](docs/VERIFICATION.md) and [performance](docs/PERFORMANCE.md) for counts, measurements and physical testing limits. Mixed-DPI monitor transitions and pointer click-through still need a human desktop check; captures are rendered application views, not a substitute for that check.

Illustrated artwork uses generated raster atlases with discrete pose sequences and short blends; it is not skeletal 3D animation. All three stages are original designs, with no franchise assets. Prompts and provenance are in [ART.md](assets/creature/ART.md). Godot and dependency notices are in `third_party/`. A license for the original project has not yet been selected.
