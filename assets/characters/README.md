# Character Models and Animations

## Active character: Custom Mixamo winter character

The runtime character is loaded from `mixamo_character_work 6.glb`. This is the custom Blender export containing the winter character mesh, its Mixamo-compatible skeleton, separated clothing meshes and the animation actions exported with the model.

The runtime loads this GLB directly. It no longer uses the old separate `Standard Run (1).fbx` retarget source.

Gameplay animation states are resolved from animation names embedded in the GLB:

- `Idle` → idle
- `Walk` → walk
- `Run` → run
- `Jump` → jump
- `Fall` → fall (when present)
- `Land` → land (when present)
- `Throw` / `Shoot` → throw (when present)
- `Hit` → hit (when present)
- `Death` → defeat (when present)

The controller falls back to its procedural visual if the model cannot be loaded or has no usable idle animation. Optional gameplay states remain optional until their corresponding clips are included in the GLB.

## Previous character assets

Previous models and animation assets are intentionally retained for rollback and comparison. Do not delete them until the new character has been tested in the running game.
