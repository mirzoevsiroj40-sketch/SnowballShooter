# base.glb + Mixamo Run compatibility probe

This is a non-destructive diagnostic. It does not replace the active KayKit character and does not retarget or modify either source asset.

## Inputs

- Target character: `res://assets/characters/base.glb`
- Mixamo animation: `res://assets/characters/Standard Run (1).fbx` (already committed on `main`)

The FBX is an animation-only Mixamo export (Without Skin). The probe reads the existing repository asset; no manual copy is needed.

## Run

From the project root, after Godot has imported the FBX:

```sh
godot --headless --path . --script res://tests/base_glb_mixamo_run_probe.gd
```

The probe prints both skeletons' bone names, the number of normalized name matches, and imported animation clip names. It exits with an error if either asset cannot be loaded or if either skeleton/AnimationPlayer is missing.

## Important

A matching bone name is only a first compatibility signal. A high match count does not prove correct bone hierarchy, rest pose, axis orientation, or retarget quality. The next step is a visual retarget test in Godot. The production character and `main` remain unchanged.
