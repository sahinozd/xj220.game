# Contributing to XJ 220 Racing

Thanks for helping improve XJ 220 Racing! Bug reports, gameplay ideas,
documentation and focused code changes are welcome.

Discuss substantial gameplay or architectural changes in an issue first.

## Reporting Bugs

Search [existing issues](../../issues) first, then use the bug-report template.
Include:

- Windows version and GPU.
- The build or commit being tested.
- Country and track, game mode, and reproducible steps.
- Expected and actual behavior; add a screenshot if you can.
- Whether the issue involves saved progress.

Do not upload personal information or private save data.
For vulnerabilities, follow [SECURITY.md](SECURITY.md), not a public bug report.

## Making Changes

1. Fork the repository and create a branch.
2. Follow the build instructions in [README.md](README.md).
3. Keep changes focused and follow [.editorconfig](.editorconfig).
4. Check your change in the real game: play it, and run the checks listed in the
   README that touch your change.
5. Update affected documentation and submit a pull request explaining the
   change, related issue and validation performed.

The game is a Godot project in [project](project). It must keep running offline.

## Gameplay Safety

- Preserve saved-data compatibility (`save.cfg` and `games.cfg`), or
  clearly document an intentional change.
- Validate keyboard menu navigation when changing menus or screens.
- Keep the original track layouts intact: changes to `project/data` should
  come from the disk data, not hand edits.
- State what you actually tested. A successful build is not a playtest.

## Artwork, Audio and Licensing

Original contributions, including code and documentation, use the
[MIT License](LICENSE). Only contribute material you are authorized to license
under MIT.

Record the creator, source, license and redistribution permission for every
asset contribution. Do not assume that an asset found online is free to
redistribute. Third-party material keeps its own terms and must be listed in
[CREDITS.md](CREDITS.md).

Do not add the original game's disk images, executables or other copyrighted
game data to the repository.

## Community and Support

Follow the [Code of Conduct](CODE_OF_CONDUCT.md).
If you would like to support development, you can
[buy me a coffee on Ko-fi](https://ko-fi.com/sahinozd).
