# Snowball Shooter

A third-person snowball arena game prototype built with **Godot 4.7.2**. The project runs in the Godot editor on desktop; CI exports Web and Android debug builds, plus a separate Linux dedicated-server build.

> **Project status:** active prototype. The latest published Android build is a pre-release/debug APK, not a stable store release.

[![Godot Character Stage Check](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/character-stage-check.yml/badge.svg?branch=main)](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/character-stage-check.yml)
[![Android APK](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/android-apk.yml/badge.svg?branch=main)](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/android-apk.yml)
[![Godot Web Preview](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/web-preview.yml/badge.svg?branch=main)](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/web-preview.yml)

## Screenshots

These are real in-game development/review captures stored in the repository.

| Yard arena | Port arena |
| --- | --- |
| ![Yard match](artifacts/phase5-review/yard_match.png) | ![Port match](artifacts/phase5-review/port_match.png) |

| Village arena | Match result |
| --- | --- |
| ![Village match](artifacts/phase5-review/village_match.png) | ![Match result](artifacts/phase5-review/match_end.png) |

Additional review captures are available in [artifacts/phase5-review](artifacts/phase5-review/) and [artifacts/phase6-review](artifacts/phase6-review/).

## Current gameplay

- Third-person snowball arena gameplay with a spring-arm camera.
- Offline bot matches, including wave-based play.
- Team Deathmatch with BLUE vs RED, a five-minute match timer, and a first-to-25 score limit.
- Multiple arena layouts, including yard, park, port, and village environments.
- Keyboard/mouse and on-screen touch controls.
- Character animation driven by an AnimationTree, including locomotion, jumps, reactions, and snowball throwing.
- Runtime graphics presets and mobile-oriented rendering settings.

The character controller and traversal features are still being refined. Check the current build and in-game settings rather than assuming every animation state is available in every mode.

## Multiplayer

The project contains multiplayer code and automated multiplayer tests. The current implementation supports:

- Public and private rooms, password-protected rooms, and room codes.
- Quick match, team selection, ready state, and host-controlled match start.
- Team Deathmatch and rounds-based room modes.
- Lobby chat, map voting, kick voting, and reconnect handling.
- Internet sessions through a WebSocket dedicated server.
- Native LAN sessions through ENet and UDP discovery.
- An optional relay mode in which the room host device simulates the match and the server relays inputs and snapshots.

**Important distinction:** normal online rooms are simulated by the dedicated server. Relay rooms are simulated by the host player's device; they do not provide the same server-authoritative trust model. LAN play is unavailable in the Web build.

See [docs/NETWORKING.md](docs/NETWORKING.md) for the architecture and current limitations, and [docs/SERVER_DEPLOY.md](docs/SERVER_DEPLOY.md) for deployment instructions.

## Run locally

1. Install **Godot 4.7.2**.
2. Open Godot Project Manager.
3. Select **Import** and choose this repository's `project.godot`.
4. Open the project and run the main scene with **F6/F5**.

The repository's CI uses Godot 4.7.2. Use that version when validating changes.

## Builds and releases

- [GitHub Releases](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/releases)
- [Latest pre-release: v0.6.1-test2](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/releases/tag/v0.6.1-test2)
- [GitHub Actions](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions)
- [Web build workflow and GitHub Pages deployment](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/actions/workflows/web-preview.yml)

The latest pre-release contains a debug Android APK. The Web workflow exports the project and deploys the main-branch build to GitHub Pages. The Android workflow builds and validates a debug APK. These outputs should not be described as a production-ready store release without separate device and release-signing checks.

See [docs/RELEASES.md](docs/RELEASES.md) for the release process and the current evidence snapshot.

## Dedicated server

The dedicated server is a Linux headless Godot export. It accepts WebSocket game traffic and exposes a plain HTTP `/health` endpoint on the same port.

For local testing:

```bash
godot --headless --path . res://scenes/server.tscn -- port=9080
curl http://127.0.0.1:9080/health
```

For Railway deployment and the public WebSocket URL, see [docs/SERVER_DEPLOY.md](docs/SERVER_DEPLOY.md).

## Project structure

- `scenes/` — game, boot, lobby, and server scenes.
- `scripts/` — player, bot, match, UI, networking, and server logic.
- `assets/` — game art, audio, fonts, maps, and character assets.
- `tests/` — headless gameplay, animation, UI, and multiplayer checks.
- `docs/` — networking, deployment, release, and licensing documentation.
- `.github/workflows/` — CI checks and Web/Android export workflows.

## Licensing

The MIT license in [LICENSE](LICENSE) applies to original source code, tests, workflows, and documentation only. It does **not** grant rights to third-party or separately licensed assets.

- See [docs/ASSET_LICENSING.md](docs/ASSET_LICENSING.md) for the asset inventory and unresolved distribution restrictions.
- See [assets/LICENSES](assets/LICENSES) and [assets/characters/LICENSES_winter_soldier.md](assets/characters/LICENSES_winter_soldier.md) for existing source and license notes.

Some Mixamo-derived source files are currently present in the public repository. Their use inside a finished game and their redistribution as raw source assets are different questions. Those files are excluded from the MIT code license and must be resolved before the repository can be represented as fully cleared for unrestricted asset redistribution.

## Maintainer and development workflow

The project is maintained by its repository owner, who directs the roadmap, architecture, implementation tasks, code review, and release decisions. Codex and Cursor are used as AI-assisted development tools; changes are reviewed and validated through pull requests and the project's CI workflows.

## Current limitations

- The game is an active prototype and may contain unfinished gameplay or UI.
- Debug APKs and Web previews are not substitutes for physical-device testing.
- Relay multiplayer relies on the host device to simulate the match.
- Room state is held in server memory and is not a persistent account or match-history service.
- Character source-asset redistribution is still under licensing review.
