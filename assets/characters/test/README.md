# base.glb + Mixamo Run retargeting

The runtime character uses `res://assets/characters/base.glb` for its model and native Idle, Walk, Jump and action clips. The native `Run` clip is removed from the runtime AnimationPlayer. Running is driven by the committed animation-only Mixamo FBX at `res://assets/characters/Standard Run (1).fbx`.

At runtime, the Mixamo source skeleton is mapped to shared humanoid bone names and drives the base character through Godot's `RetargetModifier3D`. Finger/helper bones and the extra Mixamo spine segment are intentionally not mapped because the target skeleton does not contain corresponding bones.

## Automated checks

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/base_glb_mixamo_run_probe.gd
godot --headless --path . --script res://tests/character_visual_smoke_test.gd
```

The probe verifies that the FBX animation player and retarget modifier are present, at least 15 humanoid bones are mapped, and the native `base.glb` Run clip is absent from the runtime animation player. The smoke test verifies Run switches to the Mixamo source and then returns control to the base animation tree.
