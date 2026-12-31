# dotzsh-tools

A small zsh configuration and toolbox for Linux: shell options, key bindings, completions, plugins, prompt setup, archive helpers, directory cleanup, and everyday utilities.

## Contents

| Path | Purpose |
| ---- | ------- |
| `export.zsh` | Environment variables and application paths |
| `options.zsh` | Zsh history, directory, and shell options |
| `keybinds.zsh` | Terminal key bindings |
| `update-check.zsh` | Optional repository update check |
| `completion.zsh` | Completion initialization and matching |
| `plugins.zsh` | Fzf, autosuggestions, history search, and GHCup |
| `prompt.zsh` | Zoxide and Starship prompt initialization |
| `alias.zsh` | Shell aliases |
| `func.zsh` | Loads the functions below |
| `func/unwrap.zsh` | Archive extraction with progress, transfer rate, and ETA |
| `func/wrap.zsh` | Archive compression with progress, transfer rate, and ETA |
| `func/clean.zsh` | Empties temporary folders with confirmation |
| `func/functions.zsh` | Small helpers: `mkcd`, `bak` |
| `func/baner.zsh` | ASCII banner and key/value banner output |
| `func/shot.zsh` | Playwright screenshots at multiple viewport sizes |
| `func/colors.zsh` | Shared color palette |
| `func/appimage.zsh` | Run an AppImage or create a menu shortcut |
| `func/kitty-night.zsh` | Kitty night mode toggle (Ctrl+B) |

## Installation

Clone this repository into `~/.config/zsh`, then source the configuration files from `~/.zshrc`:

```zsh
for config in \
    options.zsh \
    export.zsh \
    keybinds.zsh \
    completion.zsh \
    plugins.zsh \
    prompt.zsh \
    alias.zsh \
    func.zsh
do
    [[ -f "$HOME/.config/zsh/$config" ]] && source "$HOME/.config/zsh/$config"
done
unset config
```

### Optional repository update check

The update check is disabled by default. To enable it, add this line to
`~/.zshrc`, after loading the other configuration files:

```zsh
source "$HOME/.config/zsh/update-check.zsh"
```

Open a new terminal to start checking automatically. To check immediately in
the current interactive terminal, run the same `source` command.

The check is quiet when the repository is up to date. When an update is
available, it displays:

```text
dotzsh: an update is available. Install it? [y/N]
```

Enter `y` (or `o`) to install it, or press Enter to skip it. The update applies
only if the current branch can be fast-forwarded; restart the shell afterward
to load the changes.

The branch must have an upstream configured. Fetch failures and branches that
have diverged are reported without changing the branch; the check times out
after five seconds. Git also refuses an update that would overwrite local
changes. To disable the check, remove the `source` line from `~/.zshrc`.

**Supported formats:** `gzip`, `bzip2`, `xz`, `lzma`, `zstd`, `lz4`, `tar`, `zip`, `7z`, `rar` (including `.tar.*`, `.tgz`, `.tbz2`, `.txz` variants, etc.).

**Dependencies:**

- `file`, `stat`, `tar`, and the matching decompression tools
- `7z` (p7zip) for zip / 7z / rar
- `pv` _(optional)_ for progress on tar and compressed stream formats

### `clean`: empty temporary folders

Empties the folders listed in `CLEAN_DIRS` (by default: screenshots and downloads) after asking for confirmation.

```zsh
clean       # with confirmation (and a warning for files ≥ 1 GiB)
clean -f    # no confirmation
```

When finished, a summary shows the number of files deleted and the space reclaimed.

**Safety:** `clean` refuses to empty `/` and `$HOME`.

**Configuration:** edit the `CLEAN_DIRS` array at the top of `func/clean.zsh`:

```zsh
typeset -ga CLEAN_DIRS=(
    "$HOME/Pictures/Screenshots"
    "$HOME/Downloads"
)
```

### `mkcd`: create a directory and enter it

```zsh
mkcd my/new/directory
```

### `bak`: quick backup

Copies a file or directory to `.bak` (with a timestamp if a `.bak` already exists).

```zsh
bak config.toml          # -> config.toml.bak
bak file1 dir2           # multiple targets at once
```

### `shot`: capture a website

Requires Node.js and npm. On first use, `shot` installs Playwright under
`${XDG_DATA_HOME:-$HOME/.local/share}/shot` and downloads Chromium and Firefox
to Playwright's browser cache. By default, it captures the full page in both
browsers at 375x667, 768x1024 and 1920x1080, waits five seconds per capture,
saves to `/tmp/playwright/<url>` and enters that directory after success.

```zsh
shot -f -s -t 3 example.com             # scroll first and save to Pictures
shot -b chromium -v 1280x720 example.com # one browser and viewport
shot -o ~/Pictures/captures example.com   # choose the output directory
shot -h                                  # all options
```

`-s` saves to `/mnt/users/$USER/Pictures/playwright/<url>` and cannot be
combined with `-o`. Options must precede the URL. During each capture, finite
CSS and Web Animations are advanced to their end; infinite animations are
reset to their initial state. JavaScript-driven animations may still require
a longer `-t` delay.

## `appimage`: run or register an AppImage

Add to `~/.zshrc`:

    source "$HOME/.config/zsh/func/appimage.zsh"

Usage:

    appimage App.AppImage      # interactive menu
    appimage -r App.AppImage   # launch once
    appimage -s App.AppImage   # create an application menu shortcut

The file stays in place. Execute permission is added if needed.

## Kitty night mode

Press Ctrl+B at the prompt to toggle between your Kitty theme and a black, opaque, low-contrast theme.

Add to `~/.zshrc`:

    source "$HOME/.config/zsh/func/kitty-night.zsh"

Add to `~/.config/kitty/kitty.conf`, then restart Kitty:

    allow_remote_control yes
    dynamic_background_opacity yes

Day mode restores `~/.config/kitty/colors.conf` with 0.9 opacity.
Note: remote control lets programs running in Kitty control it.

## Customization

Progress bar colors are set through the `UNWRAP_COLOR` and `CLEAN_COLOR` arrays (ANSI codes). The hex palette in `func/colors.zsh` can be used for your prompt or other scripts.

## Requirements

- zsh 5.x or newer
- Linux (uses GNU `stat -c` and `find -printf`)

## License

MIT, see [LICENSE](LICENSE).
