# Snowball Shooter — prototype

Godot 4.7.2 third-person snowball game prototype with desktop and mobile controls.

## Current prototype

- Procedurally generated snow arena, cover, trees, and wave-based bot targets.
- Rigged Mixamo player and bot visuals driven by an `AnimationTree`.
- Third-person spring-arm camera, keyboard and mouse controls, and an on-screen touch joystick.
- Snowball projectiles, health, score, crouch, slide, climb, jump, and quick-run controls.

## Open and run

1. Install Godot 4.7.2, the version used by the repository workflows.
2. In Godot Project Manager choose **Import** and select `project.godot`.
3. Open the project and press F6/F5.

## Current limitations

- The arena and cover are still a prototype blockout. Player and bot characters use imported Mixamo assets.
- Online multiplayer is not implemented. It needs an authoritative server, lobby/matchmaking, and network replication.
- Mobile touch controls need a physical Android check and may need layout tuning for different aspect ratios.
- GitHub Actions runs Godot 4.7.2 import, animation and control smoke tests, a headless main-scene check, and a web export. It also checks the agent-skill version policy and reports whether the optional Kenney source model is present. These checks do not replace visual animation review or device testing.

## Next milestone

Review character retargeting and movement visually, tune touch controls on Android, then add match timing and team rules. Keep the offline game loop stable before starting online networking.

## Character animations

The runtime character is `assets/characters/mixamo_character_work.glb`. It contains 24 embedded clips; the gameplay assignments and external `Breathing Idle` source are documented in [`assets/characters/README.md`](assets/characters/README.md). The Kenney animation helper remains in `tools/`, but the runtime player currently loads the Mixamo GLB. The optional CI merge step runs only when `assets/characters/character-medium.glb` exists; otherwise CI explicitly reports that the Kenney build was skipped because its source model is absent.
