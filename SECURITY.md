# Security Policy

## Supported Scope

Security reports cover the current development version of XJ 220 Racing.

Relevant concerns include the Windows host (`app/`) and what it lets the game
page do, the local web server in `serve.ps1`, unsafe handling of saved data,
and vulnerabilities in bundled libraries such as three.js and WebView2.

## Reporting a Vulnerability

**Do not disclose an unpatched vulnerability, exploit details or private data
in a public issue.**

If GitHub private vulnerability reporting is enabled, use
[Report a vulnerability](../../security/advisories/new).
If that option is unavailable, contact the maintainer privately through a
contact method listed on the [GitHub profile](https://github.com/sahinozd).
Keep sensitive details out of public issues and discussions.

Include the affected build, impact, reproduction steps and any necessary
sanitized logs. Never include passwords, keys or personal data. Give the
maintainer time to investigate before public disclosure.

Ordinary gameplay bugs and feature requests belong in
[GitHub issues](../../issues).

## Running Safely

- `serve.ps1` listens on `localhost` only and serves just the `game` folder.
  Do not expose it to a network.
- The desktop app maps the `game` folder to a private virtual host, blocks
  pop-up windows and turns off developer tools. The page can only ask the host
  to quit or toggle full screen.
