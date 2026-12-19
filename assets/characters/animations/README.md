# Character animation imports

Place the imported FBX animation files in this directory. Keep the filenames exactly as listed.

## Animation files discussed

### Idle and reactions
- Breathing Idle.fbx
- Happy Idle.fbx
- Idle (1).fbx
- Idle.fbx
- Sad Idle.fbx
- Run Look Back.fbx
- Standard React Large From Front.fbx
- Warrior Idle.fbx — intentionally unassigned for now

### Locomotion
- Walking.fbx
- Standard Walk.fbx
- Slow Run.fbx
- Sneak Walk.fbx
- Running Arc.fbx
- Running Up Stairs.fbx

### Jumping and traversal
- Jump.fbx
- Jump (1).fbx
- Running Jump.fbx
- Jumping Down.fbx
- Jumping Down (1).fbx
- Climbing.fbx

### Slide
- Running Slide.fbx

## Import notes

- Do not delete or replace the existing character GLB or its embedded animations.
- Keep all FBX files in this folder, including files that are not assigned to gameplay yet.
- The names above are filenames, not guaranteed AnimationPlayer clip names. Check the imported animation library before wiring AnimationTree.
- Gameplay assignments and transition rules are documented separately in the project implementation.
