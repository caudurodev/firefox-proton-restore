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

### macOS: double-click, no Terminal

1. Download **`ProtonRestore-macOS.zip`** from the
   [latest release](https://github.com/caudurodev/firefox-proton-restore/releases/latest)
   and unzip it.
2. Double-click **Proton Restore.app**.
3. Press **Install**.

The app shows which Firefox profile it found, asks once, and offers to restart
Firefox for you. No Terminal window opens and nothing else is written.

> On the first launch of a downloaded copy macOS says *"Apple cannot check it
> for malicious software"* — the app is signed ad-hoc, not notarised (that needs
> a paid Apple Developer ID). Open **System Settings → Privacy & Security**,
> click **Open Anyway** next to Proton Restore, and double-click again. One time
> only.
>
> The app is a thin wrapper: `macos/Install Proton Restore.applescript` runs the
> same `install.sh` this repo ships, with dialogs instead of terminal prompts.

### No app, no scripts (any OS)

If you would rather not run anything at all, the same result by hand:

1. Open `about:config` and click **Accept the Risk and Continue**.
2. Type `legacyUserProfileCustomizations` into the search box.
3. Click the toggle on the `toolkit.legacyUserProfileCustomizations.stylesheets`
   row so it reads `true`.
4. Open `about:support`, find **Profile Folder** and click **Open Folder**.
5. Drag the **`chrome`** folder from the download into the folder that just
   opened, so `chrome/userChrome.css` sits next to `prefs.js`.
6. Quit Firefox completely (macOS: <kbd>Cmd</kbd>+<kbd>Q</kbd>) and start it
   again.

(Verified in Firefox 162: the search box finds the pref even while "show only
modified preferences" is on, and the row's toggle button flips it.)

### Windows: double-click

Unzip the release and double-click **`install.bat`**. It runs the PowerShell
installer in a console window — that is the only window involved, there is
nothing to type beyond confirming.

### One line, if you prefer a terminal

macOS / Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/get.sh | sh
```

Windows PowerShell:

```powershell
irm https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/install.ps1 | iex
```

Both print the profile they found, ask once, install, and offer to restart
Firefox. `get.sh` is 40 lines; it downloads the repo into a temporary folder and
calls `install.sh`.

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
macos/
  Install Proton Restore.applescript   the double-click app (dialogs)
  build-app.sh                         builds and ad-hoc signs the .app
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