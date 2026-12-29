# Research notes: reusable open-source systems

This project is being built as an original used-car trading simulator. External repositories are references, not copied wholesale. Before importing code or assets, verify the exact license file, engine version, attribution requirements, and Android performance.

## Shortlist reviewed

- [Godot Easy Vehicle Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics) — raycast-based rigid-body vehicle controller for Godot 4.2+. Relevant for a later test-drive module: suspension, traction/stability assists, gearbox and example vehicles. License must be checked in the upstream repository before vendoring.
- [Godot Third Person Controller Mobile](https://github.com/etherealxx/Godot-Third-Person-Controller-Mobile) — mobile-oriented third-person controller with virtual joystick and Godot Jolt. Useful reference for touch movement; confirm compatibility with this project's Godot version before adapting.
- [Auto-Haven](https://github.com/BorisTodor0v/Auto-Haven) — garage/repair/economy loop and dealership ideas. Reuse only after checking its license and separating compatible mechanics from its own game-specific code.
- [MAdvanced Vehicle Controller](https://github.com/Dente222/MAdvanced-Vehicle-Controller) — advanced driving features, but its README targets Godot 4.5.x; not a direct drop-in for this Godot 4.2 project.

## Integration policy

1. Prefer small, isolated systems over copying entire projects.
2. Keep the current Godot version stable until Android export is validated.
3. Do not add models, textures, sounds, or scripts without confirming their license and attribution terms.
4. Every imported system must be tested in the project before being described as working.