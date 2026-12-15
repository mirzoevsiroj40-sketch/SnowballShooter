# Kenney Animated Characters integration

This integration expects the following files from the uploaded **Animated Characters Protagonists 1.2** CC0 pack:

```
assets/kenney/
├── character-medium.glb
└── animations/
    ├── idle.glb
    ├── walk.glb
    ├── run.glb
    ├── jump.glb
    ├── shoot.glb
    └── death.glb
```

Copy the model from `Models/GLB format/character-medium.glb` and the six animation files from `Animations/GLB format/` into these paths.

The runtime imports the separate animation clips into an AnimationLibrary and attaches them to the character's AnimationPlayer. Idle, Walk and Run are looped. Shoot is mapped to the game's Throw state; Death is mapped to Defeat.

The original procedural character remains as a fallback if the model or required Idle clip is unavailable.

**Important:** the binary GLB files are not included in this source-only change. They must be copied from the supplied Kenney ZIP before the imported character is activated. The pack's License.txt identifies the assets as CC0.
