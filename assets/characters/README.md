# Character Models and Animations

## Active character: Mannequin Man

The runtime character is loaded from `mannequin-man.glb`. The GLB includes a skinned mesh, a 65-joint Mixamo skeleton, and 32 animation clips. The character visual controller maps the gameplay states to the imported clips:

- `Idle` → idle
- `Walk` → walk
- `Walk Backward` → walk_backward
- `Run` → run
- `Jump` → jump
- `Throw` → throw
- `Hit Reaction` → hit
- `Death` → defeat

All imported clips are checked by the character smoke test for non-empty animation tracks. The procedural character remains in the scene as a fallback and is not removed.

## Attribution and license

“Mannequin Man” by vinish.dev (https://vinish.dev/free-3d-models/), licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)**: https://creativecommons.org/licenses/by/4.0/. Attribution metadata is embedded in the GLB.

## Previous character assets

The Kenney character assets and generated `kenney-character-animated.glb` are retained for reference and rollback. The Kenney source pack is Kenney Animated Characters Protagonists 1.2, licensed CC0.
