# Project Rules: Time-Traveler Cozy Room (Godot 4.x)

## Tech Stack & Architecture
- Engine: Godot 4.x (Compatibility Renderer), pure GDScript with static typing (`var x: int = 0`, `func foo() -> void:`).
- Use `Resource` scripts (`.gd` extending `Resource` -> saved as `.tres`) for all items, decor sets, and audio tracks.
- Communicate across UI and gameplay nodes cleanly via Signals or an EventBus autoload (`Autoload/EventBus.gd`).
- Keep `user://save.json` for persistent progression.

## Window & UX Philosophy
- Dual-mode desktop app:
  1. "Mini Mode": Small borderless floating window (e.g., 420x260), optional Always-On-Top, draggable by holding a top bar or background.
  2. "Full Mode": Expanded window (e.g., 1280x720) for organizing clutter, viewing the Compendium, and switching Soft Furnishings.
- Zero failure states in organizing gameplay. Focus on juicy Tweens (squash & stretch, smooth scale bounce) and responsive sound effects with slight random pitch variation (0.92 - 1.08).
- Never crash if an audio or texture asset is missing; generate clean colored/text placeholders or fail gracefully with warnings.
