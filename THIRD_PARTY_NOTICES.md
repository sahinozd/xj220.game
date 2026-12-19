# Third-Party Notices

XJ 220 Racing bundles third-party libraries, fonts, models, textures and music.
They keep their own copyright and license terms; the project's
[MIT License](LICENSE) does not replace them and covers only project-owned code
and documentation.

## Original Game

XJ 220 Racing is an unofficial fan remake of a 1992 Amiga racing game. It is not
affiliated with or endorsed by that game's developer or publisher, or by Jaguar
Land Rover. "Jaguar" and "XJ220" are trademarks of their respective owners and are
used here only to describe the car.

- **Soundtrack.** The mp3 files in `game/audio` are recordings of the original
  Amiga game's music. They are **not** covered by the MIT License and remain the
  property of their copyright holders. Confirm you have permission before
  redistributing them, for example in a public release or a hosted version.
- **Track data.** The track layouts in `game/index.html` (`ORIGINAL_LAYOUTS`) and
  `tools/original-tracks.json` were read from the original game's data: per
  segment, a turn and a gradient value. Track names in the remake are new.
- **Disk images.** The original `.adf` disk images are not part of this
  repository and must not be added. `tools/adftool` works with your own copy.

## Libraries

| Component | Version | License | Use |
| --- | --- | --- | --- |
| [three.js](https://github.com/mrdoob/three.js) | r128 | [MIT](https://github.com/mrdoob/three.js/blob/r128/LICENSE) | 3D rendering (`game/three.min.js`) |
| three.js examples: `EffectComposer`, `RenderPass`, `ShaderPass`, `CopyShader`, `LuminosityHighPassShader`, `UnrealBloomPass`, `GLTFLoader` | r128 | [MIT](https://github.com/mrdoob/three.js/blob/r128/LICENSE) | Bloom and glTF loading (`game/vendor`) |
| [Microsoft.Web.WebView2](https://www.nuget.org/packages/Microsoft.Web.WebView2/1.0.3179.45) | 1.0.3179.45 | BSD-3-Clause-style; `LICENSE.txt` and `NOTICE.txt` in the package | Windows host |
| [.NET runtime](https://github.com/dotnet/runtime) | 9 | [MIT](https://github.com/dotnet/runtime/blob/main/LICENSE.TXT) | Bundled in the self-contained `XJ220Racing.exe` |

three.js is copyright 2010-2021 three.js authors. The WebView2 SDK is copyright
Microsoft Corporation. Preserve these notices when redistributing the game. The
WebView2 *runtime* is part of Windows and is not redistributed with the game.

## Fonts

Both fonts are bundled in `game/fonts` with their license files and are licensed
under the [SIL Open Font License 1.1](https://openfontlicense.org/).

- [Chakra Petch](https://github.com/cadsondemak/Chakra-Petch) by Cadson Demak
  ([OFL-ChakraPetch.txt](game/fonts/OFL-ChakraPetch.txt)).
- [Barlow](https://github.com/jpt/barlow) by Jeremy Tribby
  ([OFL-Barlow.txt](game/fonts/OFL-Barlow.txt)).

## Car Model

`game/models/car` is
["Jaguar XJ220"](https://sketchfab.com/3d-models/jaguar-xj220-b9266126580a4788acdc96e9c2f486f0)
by [Mona x Supercars](https://sketchfab.com/Car2022), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The game shows this
credit on its main menu, from `game/models/car.json`; see
[license.txt](game/models/car/license.txt). The license covers the modeller's
work only, not the carmaker's trademarks or design rights.

## Plants and Textures

From [Poly Haven](https://polyhaven.com), released under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Credit is not
required but is given here.

- **Models** (`game/models/ph`): fir_sapling_medium, grass_medium_02,
  island_tree_01, island_tree_02, shrub_02, shrub_03, wild_rooibos_bush.
- **Textures** (`game/textures`): asphalt_02, bark_brown_02, concrete_floor_02,
  gravel_floor_02, painted_plaster_wall, pine_bark, red_brick_03,
  red_laterite_soil_stones, rock_face_03, sand_01, sandy_gravel, snow_02,
  sparse_grass.

## Spectators

The crowd is baked from two models taken from the
[three.js example models](https://github.com/mrdoob/three.js/tree/r128/examples/models/gltf):

- `Michelle.glb`: a character and samba animation from
  [Mixamo](https://www.mixamo.com/) (Adobe). Use is subject to the Mixamo terms.
- `readyplayer.me.glb`: an avatar from [Ready Player Me](https://readyplayer.me/).
  Use is subject to the Ready Player Me terms.

Check both sets of terms before a public or commercial release.

## Updating These Notices

When adding or updating a library, font, model, texture or sound, record its
source, author, version and license here, and keep any license files that must
travel with it. This document is not a complete release-compliance audit or a
substitute for the original licenses.
