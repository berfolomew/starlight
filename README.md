# Starlight — The Last Lantern

A Godot 4.8 mobile-renderer space-adventure prototype. The project is intentionally self-contained: `main.tscn` hosts the runtime-built world and `main.gd` coordinates flight, combat, ship refits, mission state, UI, and save data.

## Run

Open `project.godot` in Godot 4.8+ and run `res://main.tscn`.

## Current playable loop

- Launch a patrol from the flight deck. Clear the raiders, then approach the beacon and land.
- Desktop: WASD / arrows to steer, mouse position while holding left mouse to aim/fire, Space to fire, Shift to roll, E to land, Escape to pause.
- Touch: drag the left half to steer; use the on-screen roll, fire, brake and land controls. Drag on the right to aim.
- Visit the Orbital Shipyard between sorties to refit hull, tank, gun, gyro and landing skids.
- Companion Mira periodically fires support shots during flight. Career level advances the location rotation among the asteroid belt, ocean moon and volcanic orbit.

## Implemented prototype systems

The project includes persisted credits/build selection, fuel depletion and hull failure, multiple enemy profiles, a multi-hit Dreadwing boss profile on every third career level, a moving roll maneuver, independent aim / square target feedback, approach-distance and alignment-based landing score, and runtime-assembled visible fuel tanks and skids.

## Known limitations

This remains a prototype, not the full production brief. Locations currently rotate mission naming and scenery does not yet provide distinct fully authored biomes or travel gameplay. Enemy designs are procedural mesh assemblies; there are no original imported character/ship models, animation sets, boss phases, enemy projectile behaviors, companion dialogue/progression tree, mission map, or authored landing cinematic. Audio, automated tests, export/mobile-device testing, and capture recording have not yet been supplied. The current fixed-coordinate UI needs device-level landscape and safe-area validation. The game code remains concentrated in `main.gd`.

## Source control

Source-control metadata/CLI was unavailable in the supplied workspace during this iteration. No branch or commit can therefore be reported from this environment.
