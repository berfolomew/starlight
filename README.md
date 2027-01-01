# Starlight — Spaceflight Campaign Prototype

Starlight is a Godot 4.8 3D arcade spaceflight game prototype, built around responsive third-person flight, touchscreen controls, aerobatic maneuvers, multiple player weapons, enemy ships, and an expanding campaign.

## Run

Open `project.godot` in Godot 4.8+ and run `res://main.tscn`.

## Campaign

The current campaign foundation contains eight sequential stages, each approximately 3,300 flight units long:

1. Outer Reach
2. Shattered Belt
3. Nebula Run
4. Gravity Wells
5. Fracture Corridor
6. Warfront
7. Dark Sector
8. Core Assault

Each stage includes three increasingly narrow illuminated flight gates. The safe opening becomes smaller in later stages; missing the opening causes a crash. A large boss ship appears as each new stage begins after the opening stage. Bosses use the enemy projectile system and can be targeted and destroyed by the player's weapons. The final finish gate sits at the end of the eighth stage.

The campaign is an initial repeatable stage framework. Stage-specific art, unique hazard mechanics, additional enemy classes and bespoke boss attack patterns remain future expansion work.

## Flight and controls

- Third-person chase camera and responsive arcade-style screen-space movement.
- Touchscreen flight stick, keyboard flight controls, throttle, brake and temporary boost.
- Pitch, yaw, roll and authored aerobatic maneuvers.
- Fuel use and engine-out gliding.
- Three-stage-independent upgrade controls for speed, maneuvering and maneuver animation speed.
- Preflight carrier deck with three selectable maneuver hot slots and a launch sequence.

## Weapons and encounters

- Nose gun: tap a visible meteor or enemy ship to lock it; firing continues while the target is inside the firing envelope.
- Area Strike: draw a closed circle around visible targets. It has a 15-second cooldown.
- Line Blast: swipe across visible targets.
- Mega Laser: pinch two fingers inward to set its direction; it charges for five seconds before firing.
- Enemy fleet: Scout, Striker and Heavy ships maintain distance and fire slow-moving energy bolts. A hit causes a crash.
- Campaign bosses are larger enemy ships with greater durability and slower, heavier attacks.

## Validation

Source changes are committed to the `flight-simulator-foundation` branch. Godot parser and in-game runtime validation must still be performed in Godot 4.8; source-level inspection alone does not establish runtime correctness.
