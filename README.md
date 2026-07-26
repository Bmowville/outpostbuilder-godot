# OutpostBuilder (Godot 4)

A small 3D base-builder prototype in Godot 4.  
Goal: a build-mode UI that lets you place structures, craft items, and unlock new stages as the outpost grows.

Current state: the project opens an empty `Node3D` scene. The gameplay systems below are planned and not implemented yet.

## Tech
- Godot 4 (Forward+ renderer)
- Language: GDScript (for now)

## Getting started
1. Install Godot 4.x (standard build is fine).
2. Clone this repo.
3. Open `project.godot` in Godot.
4. Press Play.

## Planned prototype scope
- Camera navigation for surveying the build area
- Build-mode placement with ghost previews and rotation
- Resource collection that feeds structure construction
- Tier unlocks that add new building options over time

## Core loop
1. Survey the outpost site.
2. Place basic structures to establish production.
3. Convert gathered resources into new buildings.
4. Unlock higher tiers as the outpost becomes self-sustaining.

## Project structure
- `project.godot` - Godot project configuration
- `main.tscn` - current empty `Node3D` scene
- `icon.svg` - project icon

The planned implementation will add `scenes/`, `scripts/`, and `assets/` as the prototype grows.

## Git notes
Godot generates `.godot/` and import caches automatically. Those are ignored by `.gitignore`.

## Roadmap (next)
- Build Mode UI: select structure → ghost preview → place
- Resource loop: gather → craft → build
- Progression: unlock tiers (stages) with new buildings and tech

## License
MIT License. See [LICENSE](LICENSE).
