# Rigged character assets

Place imported Godot-compatible GLB character scenes in this folder.

## Supported paths

- `base.glb` — shared fallback model for all character roles.
- `player.glb`, `runner.glb`, `tank.glb`, `sniper.glb` — optional role-specific models. A role-specific file takes precedence over `base.glb`.

## Model contract

- GLB 2.0, scene root inheriting `Node3D`.
- Humanoid skeleton with the same proportions and bone layout across role variants.
- An `AnimationPlayer` somewhere under the scene root.
- Animation clip names should use one of these names (case-insensitive):
  - `Idle` / `Stand`
  - `Walk` / `Walking`
  - `Run` / `Running` / `Sprint`
  - `Jump` / `Jump_Start`
  - `Fall` / `Falling` / `Air`
  - `Land` / `Landing`
  - `Throw` / `Snowball_Throw` / `Throw_Snowball`
  - `Hit` / `Hurt` / `Damage`
  - `Defeat` / `Death` / `Knockout`

The runtime builds an `AnimationTree` state machine from clips it finds. Missing clips are skipped; the current procedural character remains visible if no GLB is present.

## Mobile asset guidance

Use shared materials and texture atlases where practical, keep mesh density moderate, avoid expensive transparent materials, and author looping locomotion clips. Keep the same root orientation and approximate 2.1-unit character height so existing collision and gameplay tuning remain valid.

No binary model is included yet. Add the actual rigged GLB assets here to enable the new runtime path.
