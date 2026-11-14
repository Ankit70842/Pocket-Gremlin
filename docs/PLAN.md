# Pocket Gremlin v0.1 foundation (completed)

This is the original implementation plan. The subsequent 0.2 work is recorded
in [UPGRADE.md](UPGRADE.md); see the current README for implemented behavior.

A small, offline Windows desktop companion. A mint-colored gremlin wanders,
naps, accepts snacks and affection, and keeps you company during focus sessions.

## Acceptance criteria

- Launch a transparent, borderless, always-on-top window with an original drawn character.
- Drag the creature around the usable screen; a click pets it and a right click opens its room.
- Feed, play, sleep/wake, change accessories, and run a pauseable focus timer.
- Save needs, friendship, preferences, and position locally; recover safely from bad saves.
- Provide a decorated room mode if desktop transparency is unavailable.
- Exit and disable always-on-top from visible controls. No accounts, analytics, network or paid assets.

## Structure

`PetState` owns needs, progression and timed activity. `SaveStore` validates local
JSON. `main.gd` connects the native window, UI and interaction. `creature.gd`
draws and animates the character using Godot primitives, without imported art.
All components live in one Godot application. Rendering is separate from state
so core behavior can be tested headlessly. State is saved under Godot's user data
directory, never in the repository. No offline need decay: returning should feel welcoming.

## Milestones

1. Project foundation and runnable scene.
2. Needs, activities and deterministic state tests.
3. Animated creature and desktop interactions.
4. Companion room, toys, accessories and focus sessions.
5. Validated persistence and recovery tests.
6. Native verification, fixes, launcher and user documentation.

Each milestone gets a reviewed local commit after its relevant checks pass.
No remote publication or license selection is included.

## Implemented result (v0.1)

The foundation, state simulation, procedural character, room controls, focus
sessions, validated saves and recovery, input footprint, and portable package are
implemented. The v0.1 suites cover 51 distinct assertions and pass in headless
mode; the app integration suite also passes with native OpenGL. Actual viewport
renders were inspected. Physical OS input and multi-monitor verification remain
limited by the unavailable computer-use helper; see `VERIFICATION.md`.

The local portable package uses the official editor binary as a runtime so it
works without downloading the much larger export-template bundle. Its resource
pack is compiled and smoke-tested independently from the source folder.

## Demo

Launch, pet and drag the gremlin, open its room, feed it, throw a toy, start a
focus session, change its hat, restart and confirm state returns.

## Verification

Use a portable official Godot 4.5.1 runtime for headless script import, state and
save tests, then run the real Windows application to inspect transparency,
dragging, menus and rendering. Native window behavior cannot be proved by a
headless test. Godot's Compatibility renderer favors broad hardware support;
room mode is the fallback for compositor/driver transparency problems.
