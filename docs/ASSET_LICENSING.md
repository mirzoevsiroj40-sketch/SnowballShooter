# Asset licensing and third-party notices

This document summarizes the asset notes currently present in the repository. It is an inventory, not a representation that every file in the public Git history is cleared for unrestricted redistribution.

## Code license boundary

The repository-level MIT license applies only to original source code, tests, CI/build configuration, and documentation. It does not apply to media or other assets. Asset rights remain separate.

## Recorded asset sources

| Asset group | Recorded source / terms | Repository evidence |
| --- | --- | --- |
| HUD font | Nunito ExtraBold — SIL Open Font License 1.1 | [assets/fonts/README.md](../assets/fonts/README.md), [OFL.txt](../assets/fonts/OFL.txt) |
| UI icons | Original project artwork, recorded as CC0 | [assets/LICENSES](../assets/LICENSES) |
| Audio effects | Generated for this project, recorded as CC0 | [assets/LICENSES](../assets/LICENSES) |
| World textures | Poly Haven materials, recorded as CC0 | [assets/LICENSES](../assets/LICENSES) |
| Winter-soldier head and skin source assets | MPFB2 / MakeHuman system assets, recorded as CC0 1.0 | [character license notes](../assets/characters/LICENSES_winter_soldier.md) |
| Procedural clothing, gear, and project-authored throw animation | Recorded as created for this project | [character license notes](../assets/characters/LICENSES_winter_soldier.md) |
| Mesh simplification tool | meshoptimizer 1.3.0, MIT; used as a tool, not bundled as runtime content | [character license notes](../assets/characters/LICENSES_winter_soldier.md) |
| Blender lighting HDRI | Poly Haven CC0; documented as lighting-only and not embedded in the GLB | [character license notes](../assets/characters/LICENSES_winter_soldier.md) |

## Mixamo-derived character and animation files — unresolved distribution item

The current public tree contains Mixamo-derived content, including:

- `assets/characters/mixamo_character_work.glb`
- `assets/characters/mixamo_character_work 6.glb`
- FBX animation source files under `assets/characters/animations/`
- The external `Breathing Idle.fbx` source used by the runtime character

The character notes identify the body, skeleton, and animation source as the project's Mixamo-derived GLB. The current asset inventory does not establish a separate open-source redistribution license for those raw files.

Adobe's official [Mixamo FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) says Mixamo characters and animations may be used royalty-free in video games and other creative projects. Adobe Community's [Mixamo licensing FAQ discussion](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) distinguishes use inside a finished game from redistribution of raw character/animation files and says raw-file redistribution is not allowed.

**Conservative conclusion:** use in the finished game is distinct from publishing the raw model/animation source files in a public source repository. The Mixamo-derived files are not covered by this repository's MIT license and should not be presented as freely reusable assets.

### Required follow-up before claiming full asset clearance

1. Confirm the precise source and applicable terms for the custom character uploaded to Mixamo and for every embedded/external animation.
2. Keep the finished game build separate from downloadable raw source assets.
3. Move restricted raw Mixamo source files out of the public repository and its public Git history, or obtain written permission that clearly allows this distribution.
4. Re-run the build pipeline using an authorized asset-delivery method before removing any files from the source tree.
5. Update this inventory only after the rights and the replacement build pipeline have been verified.

No Mixamo source file has been removed or modified as part of this documentation change.

## Before adding new assets

For every new model, animation, texture, font, sound, or plugin, record:
- exact file path;
- creator and source URL;
- license name and version;
- attribution/notice requirements;
- whether redistribution in source form and in a finished game build is permitted.

Do not assume that "free to use" means "free to redistribute as a raw asset".
