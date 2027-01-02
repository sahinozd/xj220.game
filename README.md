# XJ 220 Racing

[![Support me on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/sahinozd)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF)](https://godotengine.org/)

**Twelve countries. Thirty-six circuits. Seven supercars.**

XJ 220 Racing is a 3D arcade racer in the spirit of early-'90s Amiga supercar games, made with Godot for
Windows. It is a modern remake of a 1992 Amiga racer: 35 of its 36 circuits use the original layouts, read
straight out of the game's data on the old disk images.

## Play

- Race a **20-car grid** in quick races or drive a **season** of 36 races: it starts in England, and after every
  three races you choose the next country on the world map.
- Score **points with the first ten** for the drivers' and the constructors' championship. Seven teams take part, each with its own car: Jaguar XJ220, Corvette, Porsche 959, Bugatti EB110, Ferrari F40, Lamborghini Countach and Aston Martin Virage. You drive the XJ220.
- **Watch your fuel.** A tank does not last a whole race: stop at your own box in the pit lane just past the line
  and drive off when you have enough.
- **Manage your money.** Travel and spare parts cost money, the first ten places pay prize money, and an empty bank
  account ends the season.
- **Look after the car.** Crashes and wear affect eight parts. Orange parts still work, red ones have to be replaced
  before you can go on. If you cannot pay for them, a sponsor helps out once per season.
- **Two players** on one computer, one above the other, as team mates.
- Drive with **keyboard, mouse or gamepad**, automatic or manual gears, and three steering sensitivities.
- **Pick your music** on the CD player in the dashboard, or search for a radio station.
- **Build your own circuits** in the track editor: bends, hills, trees, houses, boards and an airship with your message.
- **Save your season** under your own name in one of eight slots.
- Visit **12 countries**: England, Switzerland, Egypt, France, Germany, Italy, Brazil, Australia, USA, Canada, Japan
  and Greece, each with its own landscape, buildings, trees and light.
- Drive the **original 1992 track layouts**: every bend and hill sits where the Amiga game had it.
- Face **per-track weather** taken from the original game: fog, rain, snow, night, side winds and
  sandstorms. Grip changes with it, so brake earlier in the rain and on snow.
- Choose from **24 paints**, from classic Jaguar colours to metallic, matt and colour-shifting ones.
- Fight **opponents that race properly**: they follow a racing line, brake for corners, look for a gap,
  leave room alongside, defend, use their turbo, and sometimes make a mistake. They **adapt to how well you drive**:
  win and they get faster, struggle and they ease off.
- Pass under **bridges**, read the **corner signs** and mind the **poles that close a lane**, in the places where the
  1992 game had them. Hit a pole and it flies, but it costs you speed.
- Listen to the **original Amiga soundtrack**.

Run `build\XJ220Racing.exe`. It runs offline and needs no installation. Saves are kept per Windows user in
`%APPDATA%\Godot\app_userdata\XJ 220 Racing`.

The game needs a graphics card with Vulkan support. It adjusts its resolution while you drive to stay close to 60
frames per second. **Options > Picture** lets you choose between smooth, balanced and sharp.

### Give it to someone else

Copy the whole `build` folder. `XJ220Racing.exe` needs `XJ220Racing.pck` beside it; the credits and licence files
must travel along too.

## Controls

| Action | Keyboard |
| --- | --- |
| Accelerate / brake | ↑ ↓ or W S |
| Steer | ← → or A D |
| Turbo boost | Shift, Space or Enter |
| Gear up / down (manual gearbox) | E / Q or . / , |
| Chase or bonnet camera | C |
| Mute sound | M |
| Pause | P or Esc |
| Back in menus | Esc |
| Close the game | Shift + Esc |
| Move and choose in menus | Arrows, then Enter or Space |
| Full screen or window | F11 |

With two players, player one has the arrows, Enter, . and , and player two has W A S D, Space, E and Q.

With the mouse, the left button accelerates, the right button brakes and the wheel button is the turbo. On a gamepad,
use the left stick and the triggers, X for the turbo and the shoulder buttons for the gears; as in 1992 you can also
accelerate with the stick or with the fire button. Choose all this under **Options**.

### Track editor

| Action | Keyboard |
| --- | --- |
| Move along the road | ↑ ↓ |
| Jump to the end or the start | Shift + ↑ ↓ |
| Bend the section | ← → |
| Hill up or down | + and - |
| Add a section | Insert or Enter |
| Remove the last section | Delete |
| Practice | F1 |

The dashed line is the way back to the start, which the editor finds by itself. Saved circuits replace the original in
the same place while **Load all own tracks** is on under Options; the original is never overwritten.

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
| USA | Clear, hot | Clear | Night | Red desert on track 1, countryside, a lit highway |
| Canada | Clear, damp | Clear, damp | Rain | Autumn woods |
| Japan | Clear | Clear, wet | Night | Blossom, conifers, wooden houses |
| Greece | Clear | Clear, hot | Side winds | Rocky hills, scrub |

The original had 36 tracks; 35 of them survive on the disks (see
[tools/original-tracks.png](tools/original-tracks.png)). England's first track is not on the disks, so that
one is generated. Its bridges and closed lane are our own as well, and so are the closed lanes of Loire
Backroads and Autobahn Annex: the original warns of them in words, but the track data does not say where they are.

## Build and Run

### Requirements

- Windows 10 or 11.
- [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), standard version. Put
  `Godot_v4.8-stable_win64.exe` in `tools`.
- The Godot 4.8 export templates: in Godot, **Editor > Manage Export Templates**.

### Build

```powershell
.\build.ps1
```

This writes the game to `build`. The first build prepares all textures and models, which can take a quarter of
an hour.

### Release

Push a tag such as `v2.0.0`. GitHub Actions then builds the game and puts it in a draft release, which you check and
publish on the Releases page:

```powershell
git tag v2.0.0
git push origin v2.0.0
```

## Development

Open `project/project.godot` in Godot, or run it straight away:

```powershell
.\tools\Godot_v4.8-stable_win64.exe --path project
```

| Path | Contents |
| --- | --- |
| [project/scripts/main.gd](project/scripts/main.gd) | Race, driving, opponents, cameras and quality settings |
| [project/scripts/world.gd](project/scripts/world.gd) | Builds the landscape, road, trees, buildings, crowd and weather |
| [project/scripts/biome.gd](project/scripts/biome.gd) | How each country and kind of weather looks |
| [project/scripts/track.gd](project/scripts/track.gd) | Reads a circuit and calculates heights along the road |
| [project/scripts/roadside.gd](project/scripts/roadside.gd) | Bridges, corner signs and the poles of closed lanes |
| [project/scripts/intro.gd](project/scripts/intro.gd) | The car driving in at the start |
| [project/scripts/podium.gd](project/scripts/podium.gd), [driver.gd](project/scripts/driver.gd) | The rostrum and the drivers on it |
| [project/scripts/career.gd](project/scripts/career.gd) | Season, money, damage, repairs and saved games |
| [project/scripts/ui.gd](project/scripts/ui.gd) | The race display and the main menu |
| [project/scripts/screens.gd](project/scripts/screens.gd) | The other screens: options, map, repairs, CD player, results |
| [project/scripts/controls.gd](project/scripts/controls.gd) | Keyboard, mouse and gamepad |
| [project/scripts/pits.gd](project/scripts/pits.gd) | The pit lane |
| [project/scripts/editor.gd](project/scripts/editor.gd) | The track editor |
| [project/scripts/maker.gd](project/scripts/maker.gd) | Makes a circuit and its landscape out of road sections |
| [project/scripts/sfx.gd](project/scripts/sfx.gd) | Engine and other sound effects |
| [project/scripts/carfx.gd](project/scripts/carfx.gd) | Turbo flames, lights, dust, snow and spray |
| [project/scripts/test.gd](project/scripts/test.gd) | The checks listed below |
| [project/shaders](project/shaders) | Materials for the ground, road, trees, grass, sky, paint and more |
| [project/data](project/data) | The 36 circuits, their road sections and the world map |
| [project/baked](project/baked) | Prepared trees, spectators and car, made by the scripts in `project/dev` |
| [project/dev](project/dev) | Preparation and test scripts |
| [tools/adftool](tools/adftool) | Extracts and unpacks every file from the original `.adf` disk images |
| [tools/trackextract](tools/trackextract) | Reads the original tracks out of the unpacked `game.prg` |

### Checks

Run these from Git Bash with `project/dev/run.sh`, which plays no sound. Set `RES` and `POS` for the size and place of
the window.

| Command | Checks |
| --- | --- |
| `dev/check.sh` | Syntax of all scripts |
| `dev/run.sh --track=N --race` | Lets the drivers finish a race and prints the result |
| `dev/run.sh --track=N --duel=SKILL,RACES` | Whether the opponents adapt to a driver of fixed skill (about 1.0), and how many poles are hit |
| `dev/run.sh --intro --pics=DIR` | Pictures of the start of the game |
| `dev/run.sh --rostrum=DIR` | Pictures of the drivers on the rostrum |
| `dev/run.sh --clear=0,35` | Whether trees stand on the road, on all circuits |
| `dev/run.sh --track=N --bridges=DIR` | Pictures of the ends of the bridges, from the verge and the field |
| `dev/run.sh --tour=DIR` | Walks through every menu and a short season, and saves pictures |
| `dev/run.sh --twin=DIR` | A short race with two players, and saves pictures |
| `dev/run.sh --edit=DIR` | Builds, saves and drives a circuit in the track editor |
| `dev/run.sh --hands` | Keyboard, mouse, manual gears and refuelling |
| `dev/run.sh --track=N --smooth` | How evenly the pictures follow each other; add `--full` for full screen |
| `dev/run.sh --track=N --objects=DIR` | Pictures of all buildings, billboards and the grandstand |
| `dev/run.sh --track=N --fx=DIR` | Pictures of turbo, dust and the crowd |
| `dev/run.sh --track=N --pops=DIR` | Finds objects that suddenly appear or change while driving |
| `dev/run.sh --track=N --fades` | Compares the colour of near and far trees |
| `dev/run.sh --track=N --speed` | Frames per second during a race |
| `dev/run.sh --builds=N` | Loads circuits one after another for a minute |
| `dev/run.sh --track=N --grid=DIR` | Pictures of the different cars on the road |
| `dev/run.sh --track=N --thumb=DIR` | The loading picture of a circuit, for `assets/cards` |
| `dev/run.sh --views=DIR` | Pictures from fixed places, to compare before and after a change |
| `dev/run.sh --used=0,35` | Which files the game really uses |

The rivals' cars are made from downloaded models with `dev/cars.gd` (turned, scaled, wheels separated, lights and number
plates added); `dev/carpics.gd` takes a picture of each one.

`N` is the circuit number, from 0 to 35.

### Original disk data

The Amiga disks use a custom file table at block 12 and chains of 512-byte sectors, and most files are
packed. To extract and unpack every file from your own copy of the disks:

```powershell
dotnet run --project tools/adftool -- "<disk 1>.adf" out\d1
```

`tools/trackextract` then writes `original-tracks.json` (per segment: turn, gradient and 4 scenery slots,
plus each track's palette) and `original-tracks.png` (all layouts). The disk images are not part of this
repository.

## Contribute and Support

[Report a bug or suggest a feature](../../issues/new/choose).
For code changes, read [CONTRIBUTING.md](CONTRIBUTING.md),
the [Code of Conduct](CODE_OF_CONDUCT.md) and [security policy](SECURITY.md).

Enjoying XJ 220 Racing? [Support development on Ko-fi](https://ko-fi.com/sahinozd),
star the repository or share your feedback.

## License

Project-owned code and documentation use the [MIT License](LICENSE).
The original Amiga soundtrack, third-party models, textures, fonts and libraries keep their own terms.
See [CREDITS.md](CREDITS.md) for all makers and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for distribution
requirements.
This is a fan project; it is not affiliated with or endorsed by the original game's publisher, by Jaguar or by any
other carmaker it names.
