# Pocket Gremlin

A very small desktop roommate with oversized ears and questionable ball skills.
Built for Windows in Godot 4, with original procedural art and no online services.

<img src="docs/images/room.png" alt="Pocket Gremlin's room with needs, outfit and focus controls" width="420">

## Play it

On this machine, double-click **[Start Pocket Gremlin.cmd](Start%20Pocket%20Gremlin.cmd)**
in the project root. It uses the portable Godot runtime already downloaded into
the ignored `.tools/godot/` folder.

There is also a self-contained local bundle in `build/PocketGremlin-0.1.0/` and
an archive at `build/PocketGremlin-0.1.0.zip`. Extract the ZIP before launching
its **Start Pocket Gremlin.cmd**, and keep its files together. No installation,
account, API key, or internet connection is needed. These build artifacts and the
engine download are intentionally excluded from Git.

## Meet your roommate

| Action | What happens |
| --- | --- |
| Click the creature | Pet it, earn friendship, receive an unreasonable comment |
| Drag the creature | Move the window; dragging never counts as petting |
| To desktop | Switch to a small transparent companion that occasionally wanders |
| Open room / right-click the creature | Return to the companion controls |
| Snack | Feed a cookie; a full gremlin politely declines |
| Ball | Start a short bouncing-ball interaction; tired gremlins need rest first |
| Nap / Wake | Rest and recover energy, or wake it up |
| Outfit | Choose bare ears, a sprout, party hat, or bow tie |
| 1m / 15m / 25m / 45m | Start a focus session; 1m makes an easy demonstration |
| Pause / Resume / Stop | Control the focus timer; finishing earns a celebration |
| On top | Toggle whether the companion stays above other windows |
| Less motion | Disable wandering and reduce bounce, toy and floating animations |
| Room backdrop | Give desktop mode a solid background if transparency is troublesome |
| Quit | Save and close the app |

Escape closes the room into desktop mode. The compact room button shows the
remaining focus time while a session is active. The creature sleeps after 90
seconds without interaction when there is no active focus session. Click it to
wake it. There is no death mechanic, punishment for absence, or offline decay.
Friendship progresses from getting acquainted to certified snack provider and
eventually partners in chaos. Outfits are available from the start.

The transparent desktop has a shaped mouse-input area around the creature,
speech and room button. Surrounding areas can receive desktop input. This is a
small native window rather than a full-screen overlay.

## A two-minute demo

1. Launch, click its face, and drag it somewhere comfortable.
2. Give it a snack, throw the ball, and select Little sprout.
3. Start a 1m focus session, switch to desktop, then open the room and pause/resume.
4. Let the session complete to see its celebration.
5. Quit and relaunch. Friendship, outfit and needs should return.

## Open or run the source

Requires Windows x64, Godot **4.5 or newer**, a compatible OpenGL 3.3 driver,
and a usable display area of at least 420 × 700 pixels. Verified with official
Godot **4.5.1** on Windows and the Compatibility renderer.

For a fresh checkout:

1. Download the standard Windows x64 Godot build from the
   [official download page](https://godotengine.org/download/windows/).
   The reproducible version used here is
   [4.5.1 stable](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable).
2. Extract it; Godot is portable. Import `project.godot` and let its asset import finish.
3. Press **F5** to run the project.

No package manager, dependency installation, database setup or environment file
is needed. To use the root launcher with another Godot installation, set the
optional `GODOT_EXE` environment variable to the full Windows executable path.
For the scripts below, pass `-GodotExe` or `-GodotConsole` with the **console**
executable when it isn't in `.tools/godot/`.

```powershell
# Run from the repository root using the local portable engine.
& '.tools/godot/Godot_v4.5.1-stable_win64_console.exe' --path .

# Import, state checks, save checks, and app integration checks.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1

# Also exercise the native renderer and capture room/desktop PNGs in .tools/.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -Capture

# Produce a packed app and portable Windows ZIP; smoke-check its resource pack.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1
```

`package.ps1` accepts `-GodotConsole`, `-GodotRuntime`, and `-OutputDirectory`.
The local bundle uses the official Godot **editor binary** as its runtime plus a
compiled `.pck`. It is about 77 MB zipped, larger than a normal release-template
export, but runs without the source tree or an installed editor. A Windows export
preset is included; creating a smaller conventional `.exe` export requires the
matching official Godot export templates.

## How it works

```text
Mouse and room controls
          |
       main.gd --------> creature.gd
          |             procedural art and animation
       PetState
          |
       SaveStore ------> local JSON + previous valid backup
```

- `scripts/pet_state.gd` owns needs, activities, friendship and the focus timer.
  It has no window dependencies, so tests can advance time directly.
- `scripts/creature.gd` draws the character, accessories and reactions from that state.
- `scripts/main.gd` builds the room, handles gestures, places the native window,
  schedules wandering, and connects everything.
- `scripts/save_store.gd` validates a versioned save and writes through a temporary
  file before replacing it. The previous valid primary becomes the backup.

This keeps the simulation testable without adding services or a database. The
tradeoff is that window behavior remains platform-specific and needs real desktop
testing beyond simulation checks. Rendering runs at a capped 30 FPS.

## Saves and privacy

The normal Windows save location is:

```text
%APPDATA%\Godot\app_userdata\Pocket Gremlin\companion.json
```

Progress saves every 30 seconds and on a normal Quit. The `.bak` file retains the
previous valid save. If the primary cannot be read, the app tries the backup and
shows a recovery message. Invalid fields are sanitized; if neither file is usable,
it starts fresh and tells you. A write failure produces a warning and an on-screen
message while the app is running. Forced termination may lose the last 30 seconds.

The save includes needs, friendship, outfit, display preferences, window position,
focus time and completed sessions. A pending session returns **paused** after a
restart. Closing the app doesn't consume focus time or reduce needs. The room
opens on launch so the controls remain discoverable.

Verification and packaging scripts redirect engine data to ignored test profiles
under `.tools/`, so they don't change your normal companion. Tests use unique
fixture names and remove only their own save fixtures.

The application contains no network requests, telemetry, AI API usage, microphone
or camera input, accounts, system-wide hooks, autostart registration or background
service. It never reads the contents of your other windows. Run one copy at a time
to avoid competing saves. To reset progress manually, close the app and move both
save files to a backup folder before relaunching.

## Verification and limits

The automated suites currently pass **51 checks**: 16 simulation, 16 persistence,
and 19 application integration assertions. The same integration suite also passes
with the real Windows OpenGL renderer. The room and desktop preview PNGs above
are captures of the actual Godot viewport. See [verification notes](docs/VERIFICATION.md).

Physical pointer injection and native window screenshots could not be tested
because the computer-use helper was unavailable. Drag state transitions,
hit regions, mode sizing and window bounds are exercised programmatically, but
native click-through, multi-monitor behavior and mixed display scaling still
need a hands-on check. Transparency depends on the Windows compositor and GPU
driver; the room and solid backdrop provide alternatives.

Other deliberate limits: no sound, tray icon, global keyboard shortcuts, AI chat,
installer, or automatic updates. The ball is a short procedural toy animation,
not a physics simulation. Reduced motion keeps basic blinking. Linux and macOS
have not been tested. The portable bundle is a local build, not a signed release.

## Credits and next steps

Character art, icon and dialogue are original to this project. The application uses
[Godot Engine](https://godotengine.org/) and its bundled font. Engine and dependency
notices are in [third_party](third_party/) and copied into the portable bundle.
They apply to the engine and its dependencies. A license for the original project
has not been selected. No remote repository, deployment or public release has
been created.

Possible next additions: a cardboard-box toy, sound with mute controls, and a
smaller signed export. The current implementation takes priority over these ideas.
