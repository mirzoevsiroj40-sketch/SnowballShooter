# Character Models

The active Kenney rigged character and its animation clips are stored directly in this folder:

- `character-medium.glb` — character mesh and skeleton
- `idle.glb`, `walk.glb`, `run.glb`, `jump.glb`, `shoot.glb`, `death.glb` — animation clips

The previous `base.glb` is retained as a fallback/reference asset.

The runtime loads the Kenney model from `res://assets/characters/character-medium.glb` and loads the six clips from the same directory. Idle, Walk and Run loop; Shoot drives the Throw state and Death drives Defeat.

The source pack is Kenney Animated Characters Protagonists 1.2, licensed CC0.
