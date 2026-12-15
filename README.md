# Snowball Shooter — prototype

Godot 4.x starter project for an Android-oriented third-person cartoon snowball game.

## Included in this first prototype
- Procedurally generated snow arena and simple cover.
- Third-person player capsule and spring-arm camera.
- Keyboard movement and mouse camera control for desktop testing.
- Basic touch joystick plus throw/jump buttons.
- Snowball projectile and simple moving bot targets.
- Basic hit points and score counter.

## Open and run
1. Install Godot 4.x (Godot 4.3 or newer recommended).
2. Extract this folder.
3. In Godot Project Manager choose **Import** and select `project.godot`.
4. Open the project and press F6/F5.

## Important prototype limitations
- This is a greybox prototype: primitive meshes are used instead of final character art, animations, sounds and polished UI.
- Online multiplayer is not implemented yet. It requires a dedicated authoritative server, lobby/matchmaking and network replication.
- Mobile touch controls need testing on a physical Android device and may need layout tuning for different aspect ratios.
- The prototype has not been run through the Godot editor in this environment; import and test it in Godot before treating it as a verified build.

## Next milestone
Replace primitive player/bot visuals with cartoon assets, improve touch camera controls, add match timer/team rules, then implement offline bot behavior and test Android export. Online networking comes after the offline loop is stable.


## Character animations

The Kenney medium character uses `assets/characters/kenney-character-animated.glb`, which embeds Idle, Walk, Run, Jump, Shoot and Death in one rigged GLB. The source clips are combined by `tools/merge_kenney_glb.py` and validated by the Godot Character Stage Check workflow.
