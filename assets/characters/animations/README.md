# Animation Library

Place the compatible Mixamo FBX animation files in this folder. Keep the active character model at `assets/characters/mixamo_character_work 6.glb`.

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
- Do not replace the active character GLB or its four working embedded clips (Idle, Walk, Run, Jump) during the import stage.
- The FBX files are source assets; this folder does not mean they are already imported or wired into the runtime AnimationTree.
