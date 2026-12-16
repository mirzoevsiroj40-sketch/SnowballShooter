# Character Models and Animations

## Active character: KayKit Ranger

The runtime character is loaded from `kaykit-ranger-animated.glb`. It combines the KayKit Adventurers Ranger model with the Rig Medium animation set. The imported rig contains 23 joints and 16 animation clips.

Gameplay states are mapped to the available clips:

- `Idle` → `Idle_A`
- `Walk` → `Walking_A`
- `Run` → `Running_A`
- `Jump` → `Jump_Start`
- `Land` → `Jump_Land`
- `Throw` → `Throw`
- `Hit Reaction` → `Hit_A`
- `Death` → `Death_A`

The KayKit set does not provide a dedicated backward-walk or fall-loop clip. While airborne, the controller therefore keeps the jump animation active until the landing transition. The state-machine cross-fade is longer than the previous Mannequin setup to reduce abrupt pose changes.

The procedural character and previous GLB models are retained for fallback and rollback. Bot/player tinting is applied to duplicated imported materials so each character can retain a distinct team color.

## Source assets

- KayKit Adventurers 2.0 FREE — Ranger character.
- KayKit Character Animations 1.1 — Rig Medium animation set.

Refer to the license/readme files included with the original KayKit downloads for the applicable redistribution and attribution terms.

## Previous character assets

- `mannequin-man.glb` — previous rigged character.
- `kenney-character-animated.glb` and the individual Kenney animation assets — retained for reference and rollback.
