# Animation Library

The runtime character model is `assets/characters/mixamo_character_work.glb`, loaded by `scripts/character_visual.gd`. It contains 24 embedded clips. The older `mixamo_character_work 6.glb` export is not the model loaded by the current player script.

## Animation files to import

- `Standard Walk.fbx`
- `Walking.fbx`
- `Walking (1).fbx`
- `Walking (2).fbx`
- `Start Walking.fbx`
- `Slow Run.fbx`
- `Running.fbx`
- `Standard Run (1).fbx`
- `Run Look Back.fbx`
- `Drunk Run Forward.fbx`
- `Sneak Walk.fbx`
- `Jump.fbx`
- `Jump (1).fbx`
- `Standing Jump.fbx`
- `Running Jump.fbx`
- `Jumping Down.fbx`
- `Jumping Down (1).fbx`
- `Idle.fbx`
- `Idle (1).fbx`
- `Idle (2).fbx`
- `Warrior Idle.fbx`
- `Sad Idle.fbx`
- `Happy Idle.fbx`
- `Breathing Idle.fbx`
- `Action Idle To Standing Idle.fbx`
- `Running Slide.fbx`
- `Running Arc.fbx`
- `Standing Walk Left.fbx`
- `Standing Walk Forward.fbx`
- `Standard React Large From Front.fbx`
- `Neck Stretching.fbx`
- `Roll Kicking.fbx`
- `Climbing.fbx`

## Integration notes

- Import the FBX files into Godot without renaming the source files.
- Inspect each clip in motion before assigning it to a gameplay state.
- Classify clips as idle, walk, run, start/stop, jump/landing, reaction, or extra movement.
- The runtime AnimationTree uses the exact clip mappings listed in `../README.md`.
- `Breathing Idle.fbx` is loaded as an external clip. The other FBX files in this folder are source assets and are not automatically wired into the runtime AnimationTree.
