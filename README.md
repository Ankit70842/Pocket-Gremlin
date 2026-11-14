# Pocket Gremlin 0.2.0

A small desktop roommate with big ears, favorite snacks, occasional opinions,
and a growing affection for its snack provider. Windows / Godot 4 / offline.

<img src="docs/images/room.png" alt="Pocket Gremlin's redesigned Care tab" width="420">

## Launch

On this machine, double-click **[Start Pocket Gremlin.cmd](Start%20Pocket%20Gremlin.cmd)**
in the project root. It runs the current source using the portable Godot engine
already in `.tools/godot/`.

The self-contained build is **`build/PocketGremlin-0.2.0/`**, with an archive at
**`build/PocketGremlin-0.2.0.zip`**. Extract the archive, keep its files together,
and double-click its **Start Pocket Gremlin.cmd**. It needs no installed editor,
account, API key or internet connection. Builds and downloaded tools stay out of Git.

Existing saves migrate automatically, including original outfits, needs,
friendship, focus sessions, preferences and position. Existing friendship receives
experience credit. The original save is kept as `companion.json.v1-backup` before
the first migrated write. **Use the new launcher after upgrading; the old 0.1.0
build does not understand the new save version.**

## A roommate with a personality

A priority-based behavior director manages happy, sleepy, excited, bored, curious,
annoyed, affectionate and surprised reactions. Nonrepeating idle choices include
looking, fidgeting, stretching, yawning, sitting, hopping and wandering. At 60 XP,
a rare little magic idle joins the repertoire. The creature breathes, blinks,
looks toward the pointer, turns before walking, and blends between poses. Pickup
surprises it; dropping starts a short landing squash. Gentle attention is welcome;
rapid poking earns an opinion rather than unlimited rewards.

After five minutes without pet interaction, or when exhausted, it can nap. When
fully rested after at least 90 seconds, it can wake and stretch. Click it to wake
it manually. Inactivity means time since interacting with the pet, **not** tracking
computer-wide activity. During focus it sits quietly, suppresses spontaneous
antics and ordinary sound, but still accepts gentle direct affection.

<img src="docs/images/expressions.png" alt="Actual Godot renders of character expressions, poses and accessories" width="800">

## Care and play

| Interaction | Behavior |
| --- | --- |
| Click / Pet | Affection, friendship and experience; three-second reward cooldown |
| Drag | Move the native window with screen-boundary handling and pickup/landing poses |
| Right-click the creature | Switch between room and compact desktop mode |
| Cookie | Favorite food; a happy eating reaction |
| Berries | Light snack with a smaller fullness increase |
| Warm soup | More filling and restores some energy |
| Broccoli | Nourishing, but regarded with suspicion and an annoyed face |
| Bouncy ball | Starts a bounded bouncing ball; click it to bat it upward |
| Feather wand | Follows your pointer inside the pet window; tap near it for play rewards |
| Cardboard box | The gremlin peeks from its box; tap the box to interact |
| Nap / Wake | Recover energy or wake up manually |

Needs change slowly. A full pet refuses food; an exhausted pet refuses play, but
can always recover through sleep. There is no death, permanent lockout, or need
decay while the application is closed. Play lasts 20 seconds; restarting and toy
hits have cooldowns. Hover the reward caption to see remembered visits, pets,
meals, games and toy hits.

Affection, experience and friendship persist. The original bare ears, sprout,
party hat and bow tie remain available. Normal interaction unlocks a scarf at
30 XP, a crown at 90 XP, and a cape at 160 XP. Earned rewards remain unlocked.
The level is derived from experience; the friendship title tracks familiarity.

## Focus and breaks

The **Focus** tab provides custom **1–180 minute focus** and **1–60 minute break**
durations, a progress bar, pause/resume, reset and stop. Reset restores the current
duration paused. Breaks start only when requested. Completed focus sessions,
breaks and actual focused seconds are counted separately; restarting returns a
pending timer paused. The compact room button shows remaining time and a pause
mark. Completion celebrates without activating a minimized window.

<img src="docs/images/focus.png" alt="Custom focus and break controls" width="420">

## Settings and Windows behavior

The **Settings** tab scrolls. It includes:

- Always on top, shaped click-through around the compact pet, and a solid backdrop.
- Wandering, contextual antics, all-character animation, reduced motion, and global pause.
- Movement speed, size/UI scale, mute and volume. Sound begins muted.
- Monitor selection and explicit opt-in Windows startup for the current app location.
- A confirmed progress reset that preserves preferences and archives the old save.

Six short original synthesized cues cover food, affection, surprise, sleep, play
and rewards. Repetition is rate limited; focus suppresses ordinary cues. No sound
downloads or recordings are used.

**To tray** minimizes the app. Its native tray menu restores the room, pauses or
resumes the companion, or saves and quits. Godot cannot hide its main window, so
the taskbar entry remains available as a fallback. Focus time continues while
minimized unless paused; visual animation and wandering stop. A normal Quit saves.

Dragging selects the destination monitor by window center, including monitors with
negative coordinates. Wandering stays within its current monitor. The layout fits
the usable display area; the scale slider combines with the display scale Godot
reports. Shaped input coordinates scale with the window. Mixed-DPI hardware and
physical click-through still need hands-on verification.

Startup writes only a marked launcher in the current user's Windows Startup folder,
after you enable the option. It never enables itself during installation or tests.
Unrelated files at that location are not overwritten or deleted. Disable startup
before moving the source or portable folder, then re-enable it from the new location.

## Quick demo

1. Launch, pet the creature, and drag it to another spot.
2. Feed a cookie; later try broccoli when there is room for another meal.
3. Play with the ball, feather and box; interact with each in the character area.
4. Try an outfit and watch normal care earn a new accessory.
5. Set focus to 1 minute, start, pause/resume, and let it complete. Start a break.
6. Minimize through To tray, restore from its tray menu, then Quit and relaunch.
7. Explore Settings; scroll for sound, speed, scale, startup and confirmed reset.

## Source and verification

Requires Windows x64 and Godot **4.5+** with an OpenGL 3.3-compatible driver.
Verified with official Godot **4.5.1** and the Compatibility renderer on Windows.
The layout scales down on smaller usable areas; 420 × 700 at 100% is its room size.

For a fresh checkout, get the standard Windows x64 build from the
[official Godot download page](https://godotengine.org/download/windows/), extract
it, import `project.godot`, and press **F5** after import. The reproducible engine
used here is [4.5.1 stable](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable).
No package manager, database or environment file is required.

```powershell
# Run with the existing portable engine.
& '.tools/godot/Godot_v4.5.1-stable_win64_console.exe' --path .

# Headless import, simulation, save, migration, behavior, toy/audio, desktop and app checks.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1

# Also run native app/toy tests and render all room tabs and the expression gallery.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -Capture

# About 27 seconds of native workload observations, isolated from personal saves.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/benchmark.ps1

# Export, smoke-test and bundle the current version into a portable folder and ZIP.
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1
```

The root launcher accepts `GODOT_EXE` as an optional executable path when the
downloaded engine is elsewhere. Verification accepts `-GodotExe` (console binary),
benchmark accepts `-GodotRuntime` (GUI binary), and packaging accepts `-GodotConsole`,
`-GodotRuntime`, and `-OutputDirectory`. Packaging reads the version from the project.

The bundle uses the official editor binary as a runtime with a compiled resource
pack. It is about **77 MB compressed**. Tests, documents, personal saves, downloads
and Git history are excluded. A smaller conventional export needs matching Godot
export templates; those are not required for the provided portable build.

## Architecture

```text
Native input / Room UI -> main.gd -> PetState -> SaveStore -> versioned JSON
                            |
                        Behavior director
                            |
                     Creature + sound cues
                            |
                Desktop geometry / native tray / startup
```

`pet_state.gd` owns needs, memory, progression and timers. `behavior.gd` chooses
prioritized poses and emotions with a seedable random source. `creature.gd` blends
poses and draws original vector art with cached ellipse geometry. `room_ui.gd`
constructs controls; `main.gd` connects them. `desktop.gd` isolates native functions
and testable geometry; `sound.gd` prepares reusable PCM cues. `save_store.gd`
validates and migrates data. One application, no services or database.

## Saves, reset and privacy

```text
%APPDATA%\Godot\app_userdata\Pocket Gremlin\companion.json
```

Autosave runs every 30 seconds, on normal Quit, and after important timer actions.
Writes use a temporary file and preserve the previous valid primary as `.bak`.
Malformed fields are sanitized; an unreadable primary falls back to the backup.
If both are unusable, the app explains its fresh start. Failed writes produce a
warning. Future-version saves are never overwritten. Forced termination can lose
the last 30 seconds of ordinary care.

Before migrating v1, `.v1-backup` preserves the original save. Confirmed reset
also keeps a uniquely named `.before-reset-*` archive. Reset clears needs,
progression and timer statistics while retaining preferences. Cancelling the
confirmation changes nothing. Restore backups only with the app closed.

Verification, packaging and benchmarking redirect engine data to ignored `.tools/`
profiles. Startup tests use an explicit disposable fixture, not your Startup folder.
Run one normal app instance at a time to avoid competing saves.

The app has no network requests, accounts, telemetry, AI calls, microphone/camera
input, global input hooks or background service. It does not inspect other windows,
files or work activity. Windows startup registration is the only optional system
integration that writes outside the normal save directory, and requires your opt-in.

## Results and limits

**147 headless assertions pass** across seven suites. The native app suite also
passes **32 assertions**, including tray minimize/restore, and the native toy/audio
suite passes 11. Actual Godot viewport captures were inspected for all tabs and
12 character poses. The copied portable runtime starts with native graphics
independently of the source tree. See [verification details](docs/VERIFICATION.md).

A short native sample averaged **0.73% CPU across 12 logical processors** and peaked
at **202 MiB working set** using the full engine. Active/focus/sleep/minimized modes
ran at 30/15/15/5 FPS. UI refresh is limited to four times per second; sleeping
character redraws are further reduced. This is an observation on one machine,
not a long-running leak test or a performance promise. See [performance notes](docs/PERFORMANCE.md).

The desktop input helper was unavailable, so physical pointer injection, click-through
to other apps, real monitor transitions, Windows sign-in startup, and sound listening
were not manually verified. Programmatic native checks do not prove those behaviors.
The taskbar entry remains when minimized. The bundle is unsigned, uses a larger
editor runtime, and has no single-instance guard. Linux/macOS and OS suspend/resume
timing are untested. Actual desktop transparency still depends on compositor and driver.

## Credits and future work

Character art, icon, dialogue and synthesized sounds are original to this project.
[Godot Engine](https://godotengine.org/) and its bundled font supply the framework.
Notices in [third_party](third_party/) apply to Godot and its dependencies and are
included in the bundle. A license for the original project is not yet selected.

The original eight commits are preserved. No repository was published or pushed.
Practical next upgrades are a smaller signed runtime, extended hands-on mixed-DPI
testing, and a native single-instance/tray bridge if full taskbar hiding is needed.
