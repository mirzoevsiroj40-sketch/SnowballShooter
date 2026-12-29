# Character Models and Animations

## Active character

The runtime player and bot visual is loaded from `mixamo_character_work.glb`. It contains the shared 65-bone Mixamo skeleton and 25 embedded animation clips. Existing GLB, FBX, and animation assets remain in the repository.

The current GLB is a realistic winter-soldier restyle of the previous character: a new head with beanie and goggles, PBR outfit textures, hood, harness, pouches, backpack, and knee pads (~27.9k triangles). The skeleton and the original 24 clips are unchanged. A 25th clip, `Throw` (1.0 s, release at 0.367 s), is registered as the `throw` AnimationTree state and played at 1.5x speed when a snowball is thrown. Asset sources and licenses for the new head, outfit, and gear are listed in [`LICENSES_winter_soldier.md`](LICENSES_winter_soldier.md).

## Assigned gameplay clips

The AnimationTree exposes these exact gameplay assignments:

| Clip | Use |
|---|---|
| `Breathing Idle` | After at least 30 seconds of continuous running and 10 seconds fully stopped. Imported from `animations/Breathing Idle.fbx`; its verified FBX take is `mixamo.com`, exposed by Godot as `mixamo_com`, and explicitly registered as `external/breathing_idle`. |
| `Climbing` | Traversing a suitable low obstacle after the dynamic climb button appears. |
| `Happy Idle` | Random idle action after 3–7 seconds when health is full. |
| `Idle (1)` | Ready stance immediately after movement stops. |
| `Idle` | Calm long idle after the short idle action finishes. |
| `Jump (1)` | Short jump pressed while running. |
| `Jumping Down (1)` | Automatic drop from a high ledge; the embedded source is spelled `Jumping Dowm (1)` and is mapped explicitly. |
| `Jumping Down` | Automatic drop from a low ledge. |
| `Running Arc` | Fast crouched movement. |
| `Running Jump` | Long jump after holding jump while running. |
| `Running Slide` | Slide action while running. |
| `Running Up Stairs` | Upward movement on detected stairs or sloped stair surfaces. |
| `Sad Idle` | Idle action after multiple hits; takes priority over happy and calm idle. |
| `Jump` | Ordinary jump from rest. |
| `Slow Run` | Medium joystick movement. |
| `Sneak Walk` | Crouched movement. Speed-matched to horizontal travel. |
| Crouch idle | Runtime pose built from a planted Sneak Walk frame. Used when crouched and not moving. |
| `Walking` | Normal joystick movement. |
| `Standard React Large From Front` | Strong hit from the front while stationary. |
| `Run` | Fast movement when the quick-run toggle is active and the joystick crosses its run threshold. |
| `Throw` | Snowball throw. Played at 1.5x speed with a short hold; jump, slide, and climb can interrupt it. |

`Standard Walk`, `Warrior Idle`, `Walk`, `Run Look Back`, and all other imported clips stay in the source AnimationPlayer and are not assigned to gameplay states.

The player controller also exposes logical `Falling` and `Landing` phases. The GLB has no dedicated clips with those names, so `Falling` holds a looping airborne pose sampled from `Jump` and `Landing` reuses `Idle (1)`; these are state aliases, not new imported animations. Locomotion playback speed is the character's horizontal speed divided by each clip's native ground speed, measured from the original hips root-motion distance before in-place pinning. Releasing the joystick clears automatic sprint continuation and decelerates the player to a stop.

## Validation

GitHub Actions checks the embedded clips (the suite currently requires at least 24; this GLB now has 25 including `Throw`), the 18 requested assignments plus `Run`, exact aliases, preserved unassigned clips, AnimationTree playback nodes, mobile control wiring, crouch and slide colliders, quick-run obstacle and ledge safety, cover climbing, low and high automatic drops, uphill/downhill slope classification, jump variants, snowball throwing, directional strong-hit reaction, facing that follows velocity, locomotion speed matching, and crouched idle. Headless checks do not replace a visual in-game review of retarget quality, root motion, mobile button placement, or collision behavior in varied level geometry.
