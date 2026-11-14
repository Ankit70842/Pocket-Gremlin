# v0.3 — creature-first desktop companion

Preserve all 20 commits and v1/v2 progress. Priorities: illustrated original
creature, real animation frames, nearly invisible default UI, then evolution
and native polish. No publishing. Three matching transparent 4x6 sprite atlases
provide 24 articulated poses per stage. Existing procedural toy and sound logic
can stay; remove the always-visible room and replace it with action popups.

## Milestones and acceptance

1. Record v0.2 native baseline; inspect original artwork alpha/layout and commit
   art with exact generation prompts and provenance.
2. Build a cached atlas animation module, frame-aware accessory anchors and
   directional walk/run sequences. Inspect actual renders of all stages.
3. Replace tabs with a click menu and on-demand food, play, wardrobe, evolution,
   and focus popups. Put advanced preferences in a separate settings window.
   Default launch must show the creature alone; no toolbar or welcome panel.
4. Add save-v3 evolution eligibility, preview, explicit confirmation and reversible
   earned-stage selection, color variations, shared-time friendship and a short
   optional toy mini-game. Preserve experience, cosmetics and all prior stats.
5. Smooth native motion with acceleration and bounds; implement a minimal Windows
   bridge restricted to its launching parent, for toolwindow/tray/DPI behavior.
6. Exercise migrated saves, menus, animation, evolution, toys, tray and scaling.
   Inspect native viewport captures; repeat performance measurements, package and
   smoke-test a local v0.3 ZIP, document exact limits and commit cleanly.

Use focused milestone commits after checks. Native pointer/DPI checks require
an available desktop helper; don't substitute programmatic tests for physical QA.

## Completed release

Original Dewkin art, three stages/72 atlas cells, reversible evolution, cached pose rendering, compact action popups, floating focus timer, native parent-restricted tray bridge, accelerated wandering and existing care/progression/accessories are implemented. The final finish pass added only optional Chill Mode and interaction/stability fixes. Final essential checks: 263 headless, 57 native app and 12 native visual checks passed. Portable release uses official Godot release runtime; publishing is authorized to Ankit70842/Pocket-Gremlin. See VERIFICATION.md for physical desktop limits.

Meaningful v0.3 milestones, preserving the previous 20 commits:

- 076fb02: original three-stage art and frame metadata.
- 41f7711: earned/reversible evolution and v3 save compatibility.
- 0569c89: illustrated pose renderer and frame-aware cosmetics.
- 778d372: accelerated motion and bounded optional mini-game.
- a8f1496: creature-first UI and native tray hiding.
- 2fc13c7: favorite low-energy comfort toy.
- 12b736b: Chill Mode and final interaction polish.
- 9d1cc4a: v0.3 portable release recipe and runtime provenance.
- Final documentation commit: actual captures, verification and measured performance.

No further feature expansion is planned for this release.
