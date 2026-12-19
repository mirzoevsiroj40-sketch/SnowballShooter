# Character Models and Animations

## Active character: Combined Mixamo winter character

The runtime character is loaded from `mixamo_character_work.glb`. This is the combined Blender export containing the character mesh, the shared 65-bone Mixamo skeleton, and the animation actions.

The original gameplay states retain their exact clip names and behavior:
- `Idle` — standing / idle.
- `Walk` — normal movement.
- `Run` — faster movement.
- `Jump` — jump action.

Every animation clip embedded in the combined GLB is also registered as its own AnimationTree state. The state name is derived from the clip name with a `clip_` prefix. Scripts and HUD actions can trigger an exact source clip through `CharacterVisual.play_animation_clip(clip_name, lock_seconds)`.

The smoke tests validate the four required gameplay clips, check that the combined GLB contains at least 24 clips, and verify that each imported clip has a corresponding AnimationTree state. Visual playback, loop quality, foot sliding, and final action/button assignment still require an in-game Godot check.

The procedural visual remains available as a fallback if the combined GLB, skeleton, AnimationPlayer, or required idle animation cannot be loaded.
