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

### The three manual steps

1. In `about:config`, set
   `toolkit.legacyUserProfileCustomizations.stylesheets` to `true`.
   (This is the pref that lets Firefox read a `chrome` folder at all.)
2. Open `about:support` and click **Open Profile Folder**.
3. Copy the `chrome` folder from this repo into that profile folder, so you end
   up with `…/chrome/userChrome.css` next to `prefs.js`.

Quit Firefox completely (macOS: <kbd>Cmd</kbd>+<kbd>Q</kbd>) and start it again.

### Or let the script do it

```bash
git clone https://github.com/caudurodev/firefox-proton-restore.git
cd firefox-proton-restore
./install.sh --dry-run     # shows the profile it found, changes nothing
./install.sh               # copies the theme, enables the pref, asks first
```

The script handles the macOS and Linux profile paths, backs up an existing
`chrome` folder, and refuses to guess if it cannot find a profile — pass
`--profile "/path/to/profile"` in that case. Windows users: follow the three
manual steps above; the profile folders live under
`%APPDATA%\Mozilla\Firefox\Profiles\`.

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
install.sh                 macOS/Linux installer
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