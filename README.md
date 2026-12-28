# dotfiles (macOS)

My macOS setup: [SketchyBar](https://github.com/FelixKratz/SketchyBar) bar,
[yabai](https://github.com/asmvik/yabai) tiling, [skhd](https://github.com/asmvik/skhd) hotkeys,
[JankyBorders](https://github.com/FelixKratz/JankyBorders), zsh with Oh My Zsh + powerlevel10k, and Neovim.

## Install on a new Mac

```sh
xcode-select --install   # provides git
git clone https://github.com/Vicctor-Romero/dotfiles-macos.git ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` installs Homebrew and everything in the `Brewfile`, clones Oh My Zsh and
powerlevel10k, then symlinks the configs into `$HOME`. Existing files are kept as `*.bak.<timestamp>`.
It is safe to re-run.

## Manual steps

macOS does not let a script do these.

1. **Accessibility permission.** Run `yabai --start-service` and `skhd --start-service`, then allow both
   under System Settings → Privacy & Security → Accessibility.
2. **yabai scripting addition.** `.yabairc` runs `sudo yabai --load-sa`, which needs:
   - SIP partially disabled. Follow the
     [yabai wiki](https://github.com/asmvik/yabai/wiki/Disabling-System-Integrity-Protection)
     for the exact flags for your macOS version.
   - A sudoers entry so it runs without a password. Repeat this after every yabai upgrade,
     because the entry pins the binary's hash:

     ```sh
     echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d " " -f 1) $(which yabai) --load-sa" | sudo tee /private/etc/sudoers.d/yabai
     ```
3. **Start the rest.** `brew services start sketchybar` and `brew services start borders`.
4. **Hide the native menu bar.** System Settings → Control Center → Automatically hide and show the
   menu bar → Always.
5. **Git identity.** Not stored here:
   `git config --global user.name "..."` and `git config --global user.email "..."`.
6. **ytm-rs.** The `alt + m` hotkey opens it, but it has no Homebrew cask. Download the `ytm-rs-setup` dmg from
   [grapedjuice/aeri releases](https://github.com/grapedjuice/aeri/releases). The project is being renamed to
   aeri; if you install that build instead, change the app name on the `alt - m` line of `.skhdrc`.

## What is here

| Path | For |
| --- | --- |
| `Brewfile` | Formulae, casks, fonts, VS Code extensions, global npm packages |
| `.config/sketchybar/` | Bar items, plugins and the C helper (built by `sketchybarrc` on startup) |
| `.yabairc`, `.skhdrc` | Window manager and hotkeys |
| `.config/borders/` | Window borders |
| `.zshrc`, `.p10k.zsh` | Shell and prompt |
| `.config/nvim/` | Neovim |
| `.config/git/ignore` | Global gitignore |

To add a config: move it into this repo at the same relative path and add it to the list in `install.sh`.
