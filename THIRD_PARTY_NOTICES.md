# Third-Party Notices

XJ 220 Racing bundles a game engine, fonts, models, textures, sounds and music made by others.
They keep their own copyright and license terms; the project's
[MIT License](LICENSE) does not replace them and covers only project-owned code
and documentation. [CREDITS.md](CREDITS.md) lists every work with its maker and
source; it must travel with the game.

## Original Game

XJ 220 Racing is an unofficial fan remake of a 1992 Amiga racing game. It is not
affiliated with or endorsed by that game's developer or publisher, or by Jaguar
Land Rover. "Jaguar" and "XJ220" are trademarks of their respective owners and are
used here only to describe the car. The teams carry makes and models from the
original game (Jaguar, Chevrolet Corvette, Porsche, Bugatti, Ferrari, Lamborghini and
Aston Martin). Those names and car shapes belong to their owners too; check whether you may
use them before a public release.

- **Soundtrack.** The mp3 files in `project/assets/audio` are recordings of the
  original Amiga game's music. They are **not** covered by the MIT License and
  remain the property of their copyright holders. Confirm you have permission
  before redistributing them, for example in a public release.
- **Track data.** The layouts in `project/data` and `tools/original-tracks.json`
  were read from the original game's data: per segment, a turn and a gradient
  value. Track names in the remake are new.
- **Disk images.** The original `.adf` disk images are not part of this
  repository and must not be added. `tools/adftool` works with your own copy.

## Engine

[Godot Engine](https://godotengine.org/) 4.8 is part of `XJ220Racing.exe` and uses the
[MIT License](https://godotengine.org/license/). Godot itself contains further
components; their notices are listed in
[COPYRIGHT.txt](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt).

## What Each License Asks

| Material | License | What to do |
| --- | --- | --- |
| Cars, buildings and palms from Sketchfab | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Keep the credits, links and the note that they were changed |
| "Traditional Irish Cottage" from Sketchfab | CC0 1.0 | Nothing; credit is given anyway |
| Land outlines of the world map from [Natural Earth](https://www.naturalearthdata.com) | Public domain | Nothing; credit is given anyway |
| Trees, plants, rocks, textures and skies from [Poly Haven](https://polyhaven.com) | CC0 1.0 | Nothing; credit is given anyway |
| Recordings from [BigSoundBank](https://bigsoundbank.com) | CC0 1.0 | Nothing; credit is given anyway |
| Spectators, drivers and their movements from [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) | MIT | Keep [LICENSE-Rocketbox.md](LICENSE-Rocketbox.md) with the game |
| Fonts [Chakra Petch](https://github.com/cadsondemak/Chakra-Petch) and [Barlow](https://github.com/jpt/barlow) | [SIL Open Font License 1.1](https://openfontlicense.org/) | Keep `OFL-ChakraPetch.txt` and `OFL-Barlow.txt` with the game |

The licenses of the car and building models cover the modellers' work only, not a
carmaker's trademarks or design rights.
The origin of some of the rivals' cars (Ferrari, Bugatti and Porsche in particular) could
not be confirmed beyond the license stated on their Sketchfab page.

## Updating These Notices

When adding or updating a font, model, texture or sound, record its source, author
and license in [CREDITS.md](CREDITS.md), and keep any license files that must
travel with it. This document is not a complete release-compliance audit or a
substitute for the original licenses.
