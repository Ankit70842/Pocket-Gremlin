# Pocket Gremlin 0.2 upgrade

Keep the existing Godot application, original character, local-only data and eight
commits. Preserve v1 saves and the original four outfits. New modules isolate
behavior decisions, native desktop functions, sound and room construction from
the controller. No monitoring of other applications or online services.

## Milestones

1. Extend needs, affection, memory, experience, rewards and custom focus/breaks;
   migrate old saves without losing progress and test malformed data.
2. Add a seeded behavior director with nonrepeating idles, emotions, contextual
   reactions, quiet focus and sleep/wake cycles; test transitions.
3. Upgrade procedural animation, expressions, responsive toys and original sound.
4. Replace the crowded room with compact Care / Focus / Settings sections,
   confirmation-based reset, accessible tooltips and persistent preferences.
5. Improve screen bounds, DPI-aware sizing, click-through configuration and a native
   tray. Provide an explicit opt-in startup control, never enable it automatically.
6. Run regression and new integration checks, inspect actual rendered captures,
   measure a native run, build a local portable release and update documentation.

Every implemented milestone receives checks, diff review and a focused local
commit. Existing history remains unchanged. No publication is authorized.

## Acceptance demo

Pet, feed a favorite or disliked food, bat the ball, tease with a feather, hide in
a box, change an earned accessory, pause a custom focus/break timer, drag to a
screen edge, hide/restore through the tray, and restart with progress intact.
Contextual antics, wandering, sound, animations, scale and native input shaping
must be individually controllable. Unknown future save formats must not be overwritten.

## Completed result

All six milestones are implemented. The seven headless suites pass 147 assertions;
native app integration passes 32, and native toy/audio integration passes 11.
Care/Focus/Settings and a 12-pose gallery were rendered and visually reviewed.
The portable v0.2.0 bundle exports and launches independently of the source folder.
The original eight commits and original user data format migration are preserved.

The desktop helper was unavailable for physical input. Native programmatic tray
minimize/restore works, but retains a taskbar entry: Godot cannot hide its main
window. Startup is an explicit opt-in, tested against an isolated fixture; actual
Windows sign-in and mixed-DPI monitors require hands-on acceptance. See
`VERIFICATION.md` and `PERFORMANCE.md` for exact evidence and limits.
