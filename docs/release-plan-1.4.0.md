<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Lukas Hois-Zelinka -->
# Release plan 1.4.0 (what is left)

Status 2026-12-18. Last release: 1.3.4. Proposed version: 1.4.0 (macro engine and macro UI, first device profile,
portable mode are new features). The rule of the maintainer applies: nothing ships half done, reviewed and audited.
Steps and commands of a release: [releasing.md](releasing.md). The by-hand list is written as
`release-checklist-1.4.0.md` when the code is final.

## 1. Already on `main` since 1.3.4

- Macro engine: tap, mouse, repeat, `while_held` (#385, #388), `paste:"text"` (#386, #393), macro UI stages 1 and 2
  (#384, #387, #388, #395), import question names what a macro does (#319, #392).
- Issues #384 to #389 are still open: check each against `main`, comment, close what needs no hardware check
  (#389 is the tracking issue: close it when the others are closed).

## 2. Code still to do

| # | Item | State |
|---|---|---|
| 1 | Portable mode: one portable package for Windows, Linux and macOS (three starters at the top, shared `data/` folder) | this branch (`portable-mode`), code and docs done; checks on real hardware open |
| 2 | First device profile (wired SpaceMouse Pro starts with lower sensitivity) | on branch `default-config-linux`, not on `main`: open a PR |
| 3 | #382 RPM upgrade did not restart the running user units | bug, fix or decide to defer |
| 4 | #318 Macro keeps running when the program profile changes | bug, decide: fix or known limitation |
| 5 | #358 Windows daemon: `WM_ENDSESSION` in a message-only window (keys not released at log-off) | bug, small |
| 6 | #363 `/DEPENDENTLOADFLAG:0x800` ignores the app-local VC++ runtime | relevant for the portable folder: check together with item 1 |
| 7 | #399 No package for CachyOS/Arch | decide: out of scope for 1.4.0 or a PKGBUILD in `packaging/` |
| 8 | #390 Debian 12 build: Python for aqtinstall | CI only, optional |

Items 3 to 8 are proposals: the maintainer decides which of them are in 1.4.0.

## 3. Documents (same pull request as the feature, see `AGENTS.md`)

- `docs/configuration.md`, `docs/modes.md` (macros), `docs/installation.md` and `docs/troubleshooting.md` (portable
  mode), `packaging/windows/README.md` and `packaging/macos/README*`.
- UI changes: regenerate `site/img/` with `scripts/make-site-screenshots.sh` (macro dialog) and the captions; German
  website in parity (`scripts/check-site.sh`), German `po/de.po` with "du".
- `docs/release-notes-1.4.0.md` (HA style, "Not verified" section), wiki `docs/wiki/`, `readme.md`, website
  `softwareVersion`, version in `CMakeLists.txt` and `packaging/windows/dofscroll.manifest`
  (`scripts/check-version.sh`).

## 4. Pins and open pull requests

- Merge #398 "Refresh CI pins" and #397 (Dependabot) when green; start `refresh-ci-pins` again right before the tag.
- `scripts/check-ci-pins.sh` green.

## 5. Checks only a person can do (go into the by-hand checklist)

- Macros on a real desktop (Linux X11, Wayland paste), Windows and macOS: tap, mouse, repeat, `while_held`, paste.
- Portable package: run it from a real exFAT USB stick on Windows, Linux (with spacenavd) and macOS; the settings made on
  one system appear on the others; no file appears in `%APPDATA%`, `~/.config` or `~/Library`; `dofscroll-macos.command` and
  the permissions on macOS; the stick can be removed after Quit.
- First device profile with a real wired SpaceMouse Pro.
- Run `installers-dry-run` on `main`.

## 6. Order

1. Merge item 2 (own PR), decide items 3 to 8.
2. Portable mode (PR), macro and portable documents, screenshots.
3. Merge pins, version bump, release notes, checklist in one PR; wait for green CI.
4. By-hand checks (section 5), move verified items out of "Not verified".
5. Tag `v1.4.0`, approve the `release` environment, verify checksums and attestations.
6. After the tag: check every open issue against the release (comment, close only what is fully fixed).
