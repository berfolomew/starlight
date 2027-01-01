# Starlight — Flight Simulator Foundation

Starlight is a Godot 4.8 3D spaceflight prototype. This branch deliberately contains only the foundational flight experience. Combat, missions, enemies, companions, career progression, credits, shipyard/refitting, and landing objectives are not part of this build.

## Run

Open `project.godot` in Godot 4.8+ and run `res://main.tscn`.

## Current flight prototype

- A 3D player ship with a third-person chase camera.
- A space environment with a continuous field of stars and asteroids for visual orientation.
- Momentum-based flight: the ship's velocity takes time to align with its facing direction, so turns produce a readable drift rather than instant screen-position movement.
- Throttle, acceleration, deceleration, braking, and a temporary boost.
- Pitch, yaw, roll, and a full barrel-roll maneuver.
- Fuel use, a fuel readout, and engine-out gliding when fuel is exhausted.
- Keyboard controls and touchscreen steering/buttons.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Pitch / yaw | W/S and A/D or arrow keys | Drag the visible FLIGHT STICK: up/down pitches, left/right turns |
| Roll (manual) | Q/E | Automatic bank while steering |
| Barrel roll | B | ROLL button |
| Increase / decrease throttle | R/F | THROTTLE + / THROTTLE - |
| Brake | Space | BRAKE button |
| Boost | Shift | BOOST button |

## Scope

This is a flight-control foundation, not a complete game. The next development work should be driven by hands-on flight testing: control feel, turning response, momentum, speed range, camera behavior, and maneuver readability. Do not add combat, missions, progression, shipyard, or other game systems until the flight experience has been tested and approved.
