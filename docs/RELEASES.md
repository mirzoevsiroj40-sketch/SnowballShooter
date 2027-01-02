# Builds, releases, and validation

## Current public builds

The latest published release at the time of this documentation update is:

- [v0.6.1-test2](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/releases/tag/v0.6.1-test2) — pre-release containing `SnowballShooter-debug.apk`.
- [v0.6.0-test1](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/releases/tag/v0.6.0-test1) — earlier Android test pre-release.

Both are marked as pre-releases. The APK is a debug build and should not be represented as a store-ready production release.

## Automated build paths

| Workflow | Output / purpose |
| --- | --- |
| [Godot Character Stage Check](../.github/workflows/character-stage-check.yml) | Headless import, script checks, gameplay/animation/UI checks, and multiplayer test scripts |
| [Android APK](../.github/workflows/android-apk.yml) | Godot 4.7.2 Android debug APK export and validation |
| [Godot Web Preview](../.github/workflows/web-preview.yml) | Web export, browser smoke check, and GitHub Pages deployment from `main` |

The Linux dedicated-server export is built by the repository's Docker/Railway deployment configuration. See [SERVER_DEPLOY.md](SERVER_DEPLOY.md).

## Validation snapshot — 2027-01-02

The latest observed main-branch runs for the three workflows completed successfully:

- Godot Character Stage Check — run 225.
- Android APK — run 5.
- Godot Web Preview — run 221.

These are CI results. They do not prove that the game has been visually reviewed on every device or that an external player has completed a real match.

## Evidence of project use

GitHub reported the following release-asset download counters at the time of inspection:

| Release asset | GitHub download counter |
| --- | ---: |
| `v0.6.1-test2` — `SnowballShooter-debug.apk` | 11 |
| `v0.6.0-test1` — `SnowballShooter-debug.apk` | 12 |
| **Total download events** | **23** |

These are download events, not verified unique users, installations, active players, or external playtests. Do not describe them as 23 users. Current counters are available on the [Releases page](https://github.com/mirzoevsiroj40-sketch/SnowballShooter/releases).

## Stable-release checklist

Before publishing a non-prerelease version:

1. Resolve the asset-redistribution issue documented in [ASSET_LICENSING.md](ASSET_LICENSING.md).
2. Run the full CI workflows on the exact release commit.
3. Test the Android APK on physical devices, including first launch, touch layout, networking, and reconnect.
4. Test the Web build in current desktop and mobile browsers.
5. Run a multi-device online match against the intended public server.
6. Review performance, crashes, and known issues.
7. Create a version tag and publish a changelog with known limitations.
8. Mark the release stable only when the above checks are complete.

