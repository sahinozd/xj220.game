## Summary

Describe the change and link any related issue.

## Type of Change

- [ ] Bug fix
- [ ] Gameplay or presentation change
- [ ] Track, weather or scenery change
- [ ] Windows host or build change
- [ ] Documentation update
- [ ] Breaking change (explain below)

## Validation

List what you actually tested: desktop app, browser (which one), tracks and
game modes. A successful build is not a playtest.

## Checklist

- [ ] Changes are focused and follow `.editorconfig`.
- [ ] `.\build.ps1` succeeds and the game starts without script errors (`--flags debug`).
- [ ] The game still works offline and through `serve.ps1` in a browser.
- [ ] Keyboard menu navigation still works.
- [ ] Affected documentation is updated.
- [ ] Saved progress and existing controls are preserved, or changes explained.
- [ ] New assets have documented sources and redistribution permissions.
- [ ] Dependency or asset changes update `THIRD_PARTY_NOTICES.md`.
- [ ] No credentials, private data, `bin`/`obj`/`dist` output or original game disk data are included.

## Compatibility Notes

Describe any save-format, control or minimum-Windows changes.
