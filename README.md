# XJ 220 Racing

[![Ko-fi](https://img.shields.io/badge/Support%20me%20on-Ko--fi-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/sahinozd)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![.NET 9](https://img.shields.io/badge/.NET-9-512BD4)](https://dotnet.microsoft.com/)
[![three.js r128](https://img.shields.io/badge/three.js-r128-049EF4)](https://threejs.org/)

**Eight countries. Twenty-four circuits. One V12 supercar.**

XJ 220 Racing is a 3D arcade racer in the spirit of early-'90s Amiga supercar games, running natively on
Windows 11 or in a web browser. It is a modern remake of a 1992 Amiga racer: 23 of its 24 circuits use the
original layouts, read straight out of the game's data on the old disk images.

## Play

- Race a **20-car grid** in quick races or **3-round points championships**, one per country.
- Pick from **8 countries and 24 circuits** on a world map: England, Switzerland, Egypt, France, Germany,
  Italy, Brazil and Australia.
- Drive the **original 1992 track layouts**: every bend and hill sits where the Amiga game had it.
- Face **per-track weather** taken from the original game: fog, rain, snow, night, side winds and
  sandstorms. Grip changes with it, so brake earlier in the rain and on snow.
- Enjoy photo-textured roads, photoscanned trees and grass, a dancing crowd and the **original Amiga
  soundtrack**.
- Pick up where you left off: progress is **saved per country**.

Run `dist\XJ220Racing.exe`. It starts full screen and runs offline. The game opens with a short intro;
press any key or click to skip it.

Championship opens a world map: pick a country, then race its 3 circuits as a 3-round points
championship, same as the original Amiga game. Quick race jumps straight into a single race. The road has
3 lanes, and you usually start mid-to-back of the pack.

A championship you leave after round 1 or 2 picks up at the next round. The world map shows each country's
round in progress, best finish and titles won, and each circuit remembers your best lap. Saves are kept per
Windows user in `%LOCALAPPDATA%\XJ220Racing`.

### Play in a web browser

Run `.\serve.ps1` in PowerShell from this folder. It serves the game on http://localhost:8220 and opens it
in your default browser; press Ctrl+C to stop it. Browser saves are separate from the desktop app's saves,
and music starts after your first click or key press.

### Give it to someone else

Copy the whole `dist` folder: `XJ220Racing.exe` plus the `game` folder next to it. Nothing else needs
installing. The exe includes .NET, and the WebView2 engine comes with Windows 11.

## Controls

| Action | Keyboard |
| --- | --- |
| Accelerate / brake | ↑ ↓ |
| Steer | ← → |
| Turbo boost | Shift |
| Chase or bonnet camera | C |
| Mute sound | M |
| Pause | Esc |
| Move and choose in menus | Arrows, then Enter or Space |
| Back in menus | Esc or Backspace |
| Full screen or window | F11 or Alt+Enter |

## Circuits and Weather

Each track has its own weather, taken from the original game's per-track weather flags and descriptions:

| Country | Track 1 | Track 2 | Track 3 | Scenery |
| --- | --- | --- | --- | --- |
| England | Mild, overcast | Fog | Rain | Coast road, fields, power lines |
| Switzerland | Snow | Side winds | Clear, icy | Snowy pines, snow banks, chalets, mountains |
| Egypt | Clear | Clear, wet patches | Sandstorm | Dunes, palms, power lines |
| France | Fog | Clear | Night, snow and ice | Forest; snow and street lamps on track 3 |
| Germany | Fog | Clear | Night, rain | Damp countryside, power lines |
| Italy | Clear, icy | Side winds | Rain, green lowlands | Alpenglow peaks; green hills on track 3 |
| Brazil | Clear, wet patches | Clear | Rain | Lush greenery |
| Australia | Clear | Clear | Sandstorm | Red outback dust, dry scrub |

The original had 12 countries and 36 tracks; 35 of them survive on the disks (see
[tools/original-tracks.png](tools/original-tracks.png)). England's first track is not on the disks, so that
one is generated.

## Build and Run

### Requirements

- Windows 10 or 11 with the WebView2 runtime (included with Windows 11).
- The [.NET 9 SDK](https://dotnet.microsoft.com/download) or newer, on the build machine only.

### Build

```powershell
.\build.ps1
```

This writes a fresh, self-contained `dist` folder.

## Development

| Path | Contents |
| --- | --- |
| [game/index.html](game/index.html) | The whole game: 3D rendering (three.js), physics, AI, menus and sound |
| [game/three.min.js](game/three.min.js) | three.js r128, bundled so the game runs offline |
| [game/vendor](game/vendor) | three.js r128 add-ons: bloom, the effect chain and the glTF model loader |
| [game/fonts](game/fonts) | The Chakra Petch and Barlow fonts, with their licence files |
| [game/audio](game/audio) | The original Amiga game's soundtrack (mp3). Engine and other sound effects are synthesized, not files |
| [game/models](game/models) | The car model, plus the plant and people models |
| [game/textures](game/textures) | Photo textures for the road, ground, rock, bark and walls |
| [app](app) | The Windows host: a C# WinForms window that runs `game/` through WebView2 |
| [build.ps1](build.ps1) | Builds the single-file `XJ220Racing.exe` into `dist/` |
| [serve.ps1](serve.ps1) | Serves `game/` on localhost to play in a browser |
| [tools/adftool](tools/adftool) | Extracts and unpacks every file from the original `.adf` disk images |
| [tools/trackextract](tools/trackextract) | Reads the original tracks out of the unpacked `game.prg` |

### Original disk data

The Amiga disks use a custom file table at block 12 and chains of 512-byte sectors, and most files are
packed. To extract and unpack every file from your own copy of the disks:

```powershell
dotnet run --project tools/adftool -- "<disk 1>.adf" out\d1
```

`tools/trackextract` then writes `original-tracks.json` (per segment: turn, gradient and 4 scenery slots,
plus each track's palette) and `original-tracks.png` (all layouts). The disk images are not part of this
repository.

### Self-test

`XJ220Racing.exe --selftest out.png [--demo]` loads the game, saves a picture of what it renders, and exits.
With `--demo` it lets an autopilot race run first.

Test switches go after `--flags`, comma-separated:

| Switch | Effect |
| --- | --- |
| `noenv` | Turns off reflections |
| `nopost` | Turns off bloom and colour grading |
| `track0` to `track23` | Picks the circuit |
| `showcar` | Shows the car from the front three-quarter view |
| `nomodel` | Ignores `game/models` and uses the built-in car |
| `modelinfo` | Shows which materials the game repaints and how many wheels it found, instead of the credit |
| `noskid` | Leaves out skid marks |
| `noweather` | Turns off rain, snow, sand and lightning |
| `nointro` | Skips the intro and opens the menu straight away |
| `introhold` | Keeps the intro on screen instead of moving on to the menu |
| `nonm` | Turns off the ground bump map |
| `nancheck` | Paints invalid (NaN or infinite) pixels red |
| `debug` | Shows script errors on screen and keeps racing when the window loses focus |
| `noflora` | Uses the old built-in trees, grass and block crowd instead of the 3D models |
| `atlas` | Shows the pictures baked from the plant and people models |
| `crowdcam` | Points the camera at the grandstand |
| `holdstart` | Keeps every car on the grid, so the start can be inspected |
| `nofog` | Turns the fog off, to see how far the landscape reaches |
| `terraininfo` | Shows how many terrain heights are invalid (should be 0) |

The scanned plants are far too detailed to draw by the thousand. At start-up the game renders each one from
12 angles into a texture ("impostors"). Distant plants show that picture, lit by the track's sun, and the
nearest shrubs and grass switch to the real mesh. The large trees are always drawn as impostors. The crowd
is baked the same way from 8 frames of a dance, so the spectators move.

### Using a different car model

The game uses a glTF car model from `game/models` if there is one. Otherwise it uses its built-in car.

1. On the model's Sketchfab page, choose **Download 3D Model**, then **glTF**. You need a Sketchfab account.
2. Unzip it so that you get `game/models/car/scene.gltf`, with `scene.bin` and the `textures` folder beside
   it. A single `game/models/car.glb` works too.
3. Copy `game/models/car.json.example` to `game/models/car.json` and fill in the credit line the licence
   asks for.
4. Run `.\build.ps1`.

The game turns the car to face forward and scales it to 4.93 m long. It paints the body in each driver's
colour and spins and steers the wheels if they are separate parts of the model. If it gets something wrong,
set it in `car.json`:

| Key | Meaning |
| --- | --- |
| `rotateY` | Turns the model by this many degrees, for example `180` if it drives backwards |
| `length` | Length in metres |
| `paint` | Name pattern (a regular expression) for the materials to repaint, for example `CarPaint` |
| `credit` | Shown on the main menu |

A CC BY model may be used commercially as long as you credit the author; a CC BY-NC model may not be used in
anything sold. A CC licence covers only the modeller's work: a model of a real car also involves the
carmaker's trademarks and design rights.

## Contribute and Support

[Report a bug or suggest a feature](../../issues/new/choose).
For code changes, read [CONTRIBUTING.md](CONTRIBUTING.md),
the [Code of Conduct](CODE_OF_CONDUCT.md) and [security policy](SECURITY.md).

Enjoying XJ 220 Racing? [Support development on Ko-fi](https://ko-fi.com/sahinozd),
star the repository or share your feedback.

## License

Project-owned code and documentation use the [MIT License](LICENSE).
The original Amiga soundtrack, third-party models, textures, fonts and libraries keep their own terms.
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for credits and distribution requirements.
This is a fan project; it is not affiliated with or endorsed by the original game's publisher or by Jaguar.
