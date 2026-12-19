# Character Models and Animations

## Active character: Custom Mixamo winter character

The runtime character is loaded from `mixamo_character_work 6.glb`. The GLB contains the winter character mesh, its Mixamo skeleton (65 joints), and four embedded animation clips:

- `Idle` — standing / idle state.
- `Walk` — normal movement.
- `Run` — faster movement.
- `Jump` — jump action.

The runtime maps these exact clips into the character AnimationTree state machine. Previous GLB models and animation assets are retained for rollback and comparison.

The procedural visual remains available as a fallback if the custom GLB, skeleton, AnimationPlayer, or required idle animation cannot be loaded. Snowball throwing continues to use the existing gameplay throw behavior; the four embedded clips are the locomotion/action set currently supplied by this GLB.


## External FBX animation library

FBX clips placed in `assets/characters/animations/` are loaded at runtime by `character_visual.gd`. Each source FBX is instantiated temporarily, its animation is copied into the active character's separate `external` AnimationLibrary, and Skeleton3D track paths are redirected to the active character skeleton.

The original embedded `Idle`, `Walk`, `Run`, and `Jump` clips remain the automatic gameplay locomotion set. Imported FBX clips are exposed as additional AnimationTree states named `fbx_<filename_slug>`; they can be triggered with `play_external_animation("Source FBX filename")`. This keeps the new clips available without guessing which movement should replace the established gameplay states.

The smoke test checks that the external library exists and that imported clips contain animation tracks. Runtime visual quality, looping, root-motion behavior, and gameplay assignment still require testing in Godot.
