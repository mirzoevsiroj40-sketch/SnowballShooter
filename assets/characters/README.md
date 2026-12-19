# Character Models and Animations

## Active character: Custom Mixamo winter character

The runtime character is loaded from `mixamo_character_work 6.glb`. The GLB contains the winter character mesh, its Mixamo skeleton (65 joints), and four embedded animation clips:

- `Idle` — standing / idle state.
- `Walk` — normal movement.
- `Run` — faster movement.
- `Jump` — jump action.

The runtime maps these exact clips into the character AnimationTree state machine. Previous GLB models and animation assets are retained for rollback and comparison.

The procedural visual remains available as a fallback if the custom GLB, skeleton, AnimationPlayer, or required idle animation cannot be loaded. Snowball throwing continues to use the existing gameplay throw behavior; the four embedded clips are the locomotion/action set currently supplied by this GLB.

