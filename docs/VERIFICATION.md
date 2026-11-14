# Verification record

Verified on Windows, 14 November 2026, with Godot 4.5.1 stable
(`f62fdbde1`), Compatibility rendering, and an NVIDIA RTX 4050 Laptop GPU.

## Automated checks

Command run from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -Capture
```

Results:

| Step | Result |
| --- | --- |
| Headless editor resource/script import | Passed |
| Simulation suite | 16 checks passed |
| Persistence suite | 16 checks passed |
| Headless application integration | 19 checks passed |
| Native OpenGL application integration | The same 19 checks passed |
| Room and desktop viewport renders | Captured and visually inspected |

The 51 distinct assertions cover needs limits, petting cooldown, exhausted-play
rejection, sleep recovery, paused/cancelled/completed focus, save replacement,
malformed and unknown-version data, backup recovery, invalid types, failed writes,
UI-to-state actions, drag-versus-click handling, wardrobe selection, room sizing,
shaped desktop input configuration, and saved application progress.

`verify.ps1` fails on nonzero process status **or** Godot script/error diagnostics;
Godot sometimes returns zero even when a script fails to parse. In the restricted
shell, Godot emits a system root-certificate-store error. The runner recognizes
only that exact environmental diagnostic as non-fatal. The native run outside the
restricted shell passes without it. No app functionality uses TLS or the network.

## Portable package

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/package.ps1
```

The resource export and isolated packed-app startup smoke check passed. Only
runtime resources enter the `.pck`; tests, documentation, downloads, saves,
credentials and Git history are excluded. The local portable bundle contains the
official Godot executable, the compiled resource pack, a launcher, a brief usage
guide, and Godot/dependency license notices. Build output stays ignored by Git.

The copied runtime in `build/PocketGremlin-0.1.0/` was also launched against the
bundled pack with native OpenGL and `--quit-after 10`. It exited successfully;
its log reported the NVIDIA device and no script or engine errors. This verifies
that the portable files can start without loading the source project.

## Visual review

Reviewed actual viewport images for readable text, character edges, accessory
placement, room control bounds and compact desktop layout. The ellipse renderer
was corrected to tessellate at final size rather than scaling an antialiased
one-pixel circle, which previously blurred the character's limbs and eyes.
The screenshot fixture selects the outfit through the actual wardrobe signal.

## Not verified by these checks

The native computer-use pipe was unavailable, so physical mouse interaction,
desktop compositing screenshots, click-through to another application, mixed-DPI
monitors and multi-monitor dragging were not manually verified. Programmatic
input tests and viewport images do not establish those OS behaviors. Linux,
macOS, signed distribution and conventional export-template executables were
not tested. No public publishing occurred.

For hands-on acceptance: pet and drag, click around the compact window to confirm
desktop passthrough, toggle the backdrop, drag near monitor boundaries, pause a
focus session, quit/relaunch, and confirm the saved outfit and friendship return.
