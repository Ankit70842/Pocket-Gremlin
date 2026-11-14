# v0.3 verification

Windows, 14 November 2026. Godot 4.5.1 stable, Compatibility/OpenGL, RTX 4050 Laptop GPU. Existing history and v1/v2 saves retained; no feature removal for interface simplification.

## Executed checks

Final `scripts/verify.ps1 -Capture`: all steps passed.

| Suite | Headless checks |
| --- | ---: |
| State, needs and reversible Chill Mode | 19 |
| Save validation, recovery and Chill preference | 17 |
| Existing progression, focus and migration | 21 |
| Evolution eligibility, atlas poses and metadata | 84 |
| Acceleration, bounded mini-game and energy reserve | 18 |
| Priority behaviors, sleep, focus and idles | 40 |
| Frame rendering, toys and sound gating | 12 |
| Desktop geometry and startup fixtures | 13 |
| Integrated actions, preferences and reset | 39 |
| **Total** | **263** |

Native app integration: **57 passed**; native visual/toy/audio: **12 passed**. These overlap the headless checks. Native additions check popup minimum sizes and usable-screen bounds across seven views, actual Win32 toolwindow state, hide/restore and rejection of a forged parent process. Tests invoke application actions and inspect native state; they are not physical mouse automation.

Actual Godot viewport captures in `docs/images/v03-*.png` include creature-only startup, menu, feeding, play, wardrobe, evolution, focus, preferences and a three-stage pose gallery. The native capture environment uses 125% desktop DPI. Reviewed for readable controls and no cropped creature or stretched panels. Controls remain responsive when the pet is paused.

`package.ps1` exported the v0.3 PCK, passed headless startup and produced the portable directory/ZIP. The bundled official Windows release runtime was also launched natively with the PCK and reached the ready message with its native bridge available. User saves were isolated through APPDATA/LOCALAPPDATA for checks. The sandbox-only certificate-store warning is excluded narrowly by the wrapper; native final verification produced no such diagnostic.

## Boundaries

The desktop automation helper was unavailable. Physical pointer click-through, taskbar appearance, prolonged gaming coexistence and actual mixed-DPI monitor crossing were not manually verified. Geometry and native window-style checks passed, but do not replace human desktop QA. The executable is unsigned, so Windows may show a reputation warning. Run one instance at a time.

The performance sample is short, not a leak or battery test. Generated artwork has 24 articulated poses per stage with timed sequences and blends, rather than a hand-drawn frame for every intermediate movement. No unnecessary new gameplay systems were added in the final finish pass.

Historical v0.2 evidence is retained in [V02_VERIFICATION.md](V02_VERIFICATION.md).
