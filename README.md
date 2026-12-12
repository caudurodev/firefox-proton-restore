# Proton Restore for Firefox

Firefox 162 ships **Nova** — a redesign with pill-shaped tabs, a violet gradient
across the toolbar, a pill address bar, 24px-rounded menus and a violet accent
colour. `browser.nova.enabled` is now a *locked* pref, so there is no switch to
turn it off any more.

This is a userChrome/userContent theme that puts the previous look — Firefox's
Proton design — back. Pure CSS, no patches, no extensions, nothing to build.

|                | Nova (Firefox 162 default)                       | With Proton Restore                              |
| -------------- | ------------------------------------------------ | ------------------------------------------------ |
| **Light**      | ![Nova, light](docs/nova_light.png)              | ![Restored, light](docs/proton_light.png)        |
| **Dark**       | ![Nova, dark](docs/nova_dark.png)                | ![Restored, dark](docs/proton_dark.png)          |

## What it changes

Everything here is expressed with the same design tokens Firefox itself uses,
so it keeps working when Mozilla reshuffles internal selectors.

- **Accent colour** back to blue (`#0060df` light / `#00ddff` dark) instead of
  Nova's violet, including links, focus rings, attention icons and selected
  states.
- **Corner radius scale** back to 2/4/8/16px. Nova doubled it, so buttons, menu
  entries, popups and the address bar were all 12–24px pills.
- **Toolbar wash** removed: Nova paints a violet-to-orange gradient over the
  toolbox and turns the toolbar white in light mode. Proton's neutral
  `#eaeaed` / `#1c1b22` surfaces are back.
- **Tabs**: 36px tall, flat, transparent when inactive, solid selected tab with
  a level-1 shadow — no filled pills and no gradient border on the active tab.
- **Address bar**: an 8px rounded rectangle with a 1px border and a 2px accent
  focus ring, instead of a 24px pill that grows when results open. The results
  panel and its rows are squared off to match.
- **Menus and panels**: 8px popups with 4px menu items, solid backgrounds and
  the old drop shadows.
- **Shadow tokens** restored — Nova made every shadow colour transparent, which
  flattened the whole UI.
- **Icon sizes** back to 12/16/24/32px so toolbar buttons are not oversized.
- **"List all tabs"** gets Proton's chevron back (Nova replaced it with a
  magnifier-window icon that no longer has a Proton equivalent in the package).
- **New tab page**: corner radii, background and accent reverted. Nova's *layout*
  on that page is left alone — see [Known limits](#known-limits).

Tested on Firefox 162.0 (macOS, light and dark), and against the Proton styles
that are still compiled into the binary.

## Install

### One line

macOS / Linux — Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/get.sh | sh
```

Windows — PowerShell:

```powershell
irm https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/install.ps1 | iex
```

The installer prints the Firefox profile it found, asks once, copies the theme
and offers to restart Firefox for you. Prefer to read before running? `get.sh`
is 40 lines and only downloads the repo and calls `install.sh`.

### Point and click

1. **Download the [latest release](https://github.com/caudurodev/firefox-proton-restore/releases/latest)**
   (`ProtonRestore.zip`) and unzip it.
2. Double-click **`install.command`** on macOS, **`install.bat`** on Windows.
3. Confirm the dialog. That is the whole install.

macOS may refuse the first launch with *"install.command cannot be opened
because it is from an unidentified developer"* — that is Gatekeeper on an
unsigned script. Open **System Settings → Privacy & Security**, click
**Open Anyway** next to it, then double-click again. It only happens once.

### By hand

No scripts, any OS:

1. In `about:config`, set
   `toolkit.legacyUserProfileCustomizations.stylesheets` to `true`.
   (This is the pref that lets Firefox read a `chrome` folder at all.)
2. Open `about:support` and click **Open Profile Folder**.
3. Copy the `chrome` folder from this repo into that profile folder, so you end
   up with `…/chrome/userChrome.css` next to `prefs.js`.

Quit Firefox completely (macOS: <kbd>Cmd</kbd>+<kbd>Q</kbd>) and start it again.

### What the installers touch

Exactly two things inside one Firefox profile:

- `<profile>/chrome/` — the theme. An existing folder of that name is moved to
  `chrome.backup-<timestamp>`, never deleted, so re-running is also how you
  update or switch to a new version.
- one line appended to `<profile>/user.js` —
  `user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);`

Nothing else is created, downloaded permanently, or left behind. If several
Firefox profiles exist, the installer shows them and asks instead of guessing;
`--profile "<path>"` / `-Profile "<path>"` skips the question, `--dry-run` /
`-DryRun` only reports what it would do.

## Files

```
chrome/
  userChrome.css           entry point: imports the modules below
  userContent.css          new tab page tokens
  theme/
    01-tokens.css          radius scale, accent, surfaces, shadows, icon sizes
    02-tabs.css            tab strip: geometry, hover/selected, no gradient
    03-address-bar.css     address bar and results panel geometry
    04-panels.css          menus, popups, menu items
    05-window.css          toolbox wash, separators, "list all tabs" icon
  variants/
    square-corners.css     optional: no rounding anywhere
    compact.css            optional: tighter toolbars, tabs and menus
install.sh                 macOS/Linux installer (CLI)
install.command            double-click entry point for macOS
install.ps1                Windows installer
install.bat                double-click entry point for Windows
get.sh                     bootstrap used by the one-line install
```

Each module is commented with the Proton value it restores and why Nova changed
it, so you can edit or delete individual pieces.

## Variants

Both are additive — import them *after* `userChrome.css` does its work, by
appending a line to the end of `chrome/userChrome.css`:

```css
@import url("variants/compact.css");
```

- `variants/square-corners.css` — kills all rounding (tabs, buttons, fields,
  menus).
- `variants/compact.css` — 28px tabs, 6px toolbar padding, tighter urlbar and
  menu rows.

## Customising

All colours and sizes are plain CSS custom properties in
`theme/01-tokens.css`, and every declaration is marked `!important` — that is
required, because `userChrome.css` is a user-origin stylesheet and loses to
Firefox's own rules otherwise.

Want a different accent? Change `--color-accent-primary`,
`--color-accent-primary-hover` and `--color-accent-primary-active` in that file.
Prefer the old 4px tab corners? Set `--tab-border-radius: 4px`.

## Known limits

- **The new tab page** keeps Nova's layout (search box, shortcuts, spacing).
  Its colours and corner radii are reverted, but rearranging that page in CSS
  means targeting the React app's generated class names, which break often.
- **The sidebar revamp** (`sidebar.revamp`) is a separate feature from Nova.
  CSS can restyle it but cannot bring back the pre-162 sidebar's behaviour; in
  Firefox 162 you can still set `sidebar.revamp` to `false` in `about:config`.
- **Internal selectors move.** Anything that is not a design token is pinned to
  a specific Firefox build; if an update changes something, check the
  `chrome://browser/skin/` stylesheets shipped with that build and adjust the
  matching rule.
- **Themes** (complete Firefox themes from AMO) set their own colours and will
  override parts of this; the geometry fixes still apply.
- This changes UI, not behaviour. Nothing here is a privacy or security tweak.

## Uninstall

Delete the `chrome` folder from your profile and restart. If you used
`install.sh`, any folder it replaced is still there as
`chrome.backup-<timestamp>`; the installer also added one line to `user.js`,
which you can remove.

## License

MIT — see [LICENSE](LICENSE). Not affiliated with or endorsed by Mozilla.
"Firefox" is a trademark of the Mozilla Foundation.