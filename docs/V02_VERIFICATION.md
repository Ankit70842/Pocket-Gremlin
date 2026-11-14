# Pocket Gremlin 0.2.0 verification

Windows, 14 November 2026. Official Godot 4.5.1 stable (`f62fdbde1`),
Compatibility/OpenGL renderer, NVIDIA RTX 4050 Laptop GPU. Original baseline:
51 assertions passed before development; all eight previous commits retained.

## Checks executed

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -Capture
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/benchmark.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1
```

| Suite | Headless | Native |
| --- | ---: | ---: |
| State/needs regression | 16 passed | — |
| Save regression and recovery | 16 passed | — |
| Progression, focus/breaks and migration | 21 passed | — |
| Priority behavior and repetition | 40 passed | — |
| Toy hit geometry, motion and audio gating | 11 passed | 11 passed |
| Desktop geometry and startup fixture | 13 passed | — |
| Integrated room, settings and reset | 30 passed | 32 passed |

147 headless assertions pass; the native app adds minimize/restore assertions.
The tests cover invalid food, play cooldowns, locked outfits, experience credit,
the original v1 archive, future-version write protection, custom timer boundaries,
separate break statistics, paused data, varied idles, quiet focus with direct
affection, sleep recovery, real toy hit locations, sound rate limits, negative
monitor coordinates, scale fitting, escaped startup launchers, refusing unrelated
startup files, UI signal wiring, reset confirmation, preserved preferences and
reward messages surviving their triggering interaction.

The last native capture run covered the production UI, behavior, migration and
motion-control changes. No physical input is implied.

The runner checks exit status and Godot error diagnostics, since a script parse
failure can return zero. The restricted shell emits a root-certificate-store
diagnostic; only that exact environmental diagnostic is treated as non-fatal.
Native runs pass without it. The application does not use TLS or networking.

## Build checks

The versioned resource pack exports and passes startup from outside the source
folder. The copied `build/PocketGremlin-0.2.0/Godot.exe` was launched with the
bundled `.pck`, native rendering, isolated test profile and `--quit-after 15`.
Its log reports the expected GPU and no script/engine errors. The process exits.

Both actual `Start Pocket Gremlin.cmd` launchers (source and portable folder)
were also executed with an isolated profile. Each created exactly one new native
Godot window. Only those test processes were then stopped; normal user saves
were not touched. The source launch log reports native OpenGL without errors.

The ZIP was inspected: Godot executable, resource pack, launcher, usage guide,
Godot license and copyright notices. No saves, credentials, source tests or Git
history enter the bundle. Output is about 77 MB compressed and remains ignored.

## Visual review and fixes

Inspected actual room, Focus, Settings, compact desktop and 12-pose gallery renders.
Reviewed text bounds, contrast, outfit placement, eye expressions, secondary motion,
and the room footer. The compact window is 240 × 320 logical pixels so hopping hats,
pickup feet, effects and the room button have room. Its input polygon scales with
the native window and changes for toys and visible speech.

Fixed regressions discovered during work:

- JSON version values deserialize as floats; membership checks rejected otherwise
  valid saves. Numeric version comparison now accepts v1/v2 and rejects wrong types.
- A headless dummy audio backend retained playback objects. Tests validate cues
  without starting dummy playback; normal audio resources are stopped and released.
- Godot rejects hiding its main window. The tray path now uses supported native
  minimization with a retained taskbar fallback.
- Direct focus petting was being suppressed; gentle responses remain available.
- Reward bubbles were overwritten by the interaction that earned them. Rewards
  are now shown after the triggering action and deferred during active focus.
- Animation bounds, the desktop button hit region, reset archive uniqueness,
  global pause persistence and the cursor-reaction toggle were tightened.

## Manual limitations

The computer-use native pipe and browser host were unavailable. No physical
click/drag, tray-menu click, desktop compositing screenshot, mixed-DPI monitor,
real Windows sign-in startup or subjective sound-listening check was completed.
The startup file workflow is tested only against disposable fixture paths.
Native programmatic minimization and restore did pass. The viewport screenshots
are rendering evidence, not evidence of clicks reaching another application.

For hands-on acceptance: pet/drag, bat each toy, click around the compact outline,
try a second monitor and UI scale, mute/unmute, scroll Settings, minimize/restore
from the tray, and quit/relaunch. Enable startup only if desired; disable it before
moving the app folder. Run one instance at a time. Performance observations are
in `PERFORMANCE.md`; they do not establish long-duration leak freedom.
