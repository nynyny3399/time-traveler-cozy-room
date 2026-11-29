# Project Rules: Time-Traveler Cozy Room (Godot 4.x)

## Tech & Architecture
- Engine: Godot 4.x (`gl_compatibility` renderer, do not switch to Forward+). Pure statically-typed GDScript.
- Autoloads (lowercase dir): `autoload/EventBus.gd` (cross-system signals) and `autoload/AudioManager.gd` (BGM, ambient mixer, SFX with random pitch `0.92 ~ 1.08`).
- Data-driven `Resource` scripts (`.tres`):
  - `resources/ItemData.gd` -> `resources/items/*.tres`
  - `resources/DecorData.gd` -> `resources/decor/*.tres`
  - `resources/SetData.gd` -> `resources/sets/*.tres`
  - `scripts/resources/AudioTrackData.gd` (audio track definitions)
- Source of Truth: Once a `.tres` exists, it is the sole runtime truth. `docs/` tables are design drafts only; do not duplicate-maintain stats across `.md` and `.tres`.
- Persistence: Save to `user://save.json` with `"version": 1`. Recompute `unlocked_*` from `codex` + `SetData` on load to prevent stale unlock drift.

## Locked Enum Values (Do Not Invent New Strings)
- `era`: `modern` (daily items) | `ancient` | `retro` | `future` (3 room skins & artifacts).
- `material_type` (6 SFX buckets): `paper` | `plastic` | `metal` | `glass` | `fabric` | `wood_ceramic`.

## Window, UX & Non-Goals
- Dual-mode desktop app (`scripts/WindowController.gd`, 16:9 base):
  - **Mini Mode**: `420x236` borderless, draggable, optional Always On Top, shows clean 2-wall dollhouse Home Room only.
  - **Expand Mode**: Non-fullscreen single-window expansion (`960x540` default, user-resizable between `640x360` and ~half-screen max) for zoomed-in sorting areas (desk, bedside, future living room; travel suitcase/hotel when abroad), Compendium, and fixed-anchor decor switching.
- Organizing feel: Zero failure states (wrong bin gently bounces back), juicy squash & stretch Tweens, missing audio/texture assets must degrade gracefully with placeholders + `push_warning`, never crash.
- **Strict Non-Goals**:
  - No free-placement / isometric grid furniture building (fixed perspective anchors only).
  - No hover-to-sort trigger, no fail states / limited tray game-over.
  - No generative AI for final game art (hand-drawn assets only; placeholders stay in `assets/placeholders/`).

## Collaboration & Docs Hygiene
- Git discipline: Always commit before handing off between Antigravity and Claude Code. Never edit concurrently on an uncommitted tree.
- Keep `AGENTS.md` under 80 lines (ironclad rules only, no progress logs).
- When a milestone in `docs/GDD.md` finishes or a core spec changes, overwrite the relevant line in `docs/GDD.md` directly (no append-only history) and notify the user.

## On-Demand Docs (Read Only When Relevant)
- `docs/GDD.md`: Core loop, Non-Goals, MVP checklist.
- `docs/ROOM_ASSET_SPEC.md`: 2-wall dollhouse room layers (2560x1440, 2x, 16:9) & 6 fixed decor anchors.
- `docs/SET_UNLOCKS.md`: MVP 3 sets, ambient tracks, and `save.json` schema.
- `docs/ITEM_CATALOG.md`: 75-item draft catalog & excuse copywriting.
