# dotfiles (macOS)

A tiling desktop for a MacBook with a hardware island: a floating
[SketchyBar](https://github.com/FelixKratz/SketchyBar) capsule in Tokyo Night colors, built around the
island instead of fighting it, driven by [AeroSpace](https://github.com/nikitabobko/AeroSpace)
workspaces. And a pixel cat that lives in the bar.

![The cat walks in, grooms, leans on the island, hunts and falls asleep](docs/cat.gif)

<sub>Drawn from the cat's sprite sheet by `cat/make_preview.py`; not a screen recording.</sub>

## What you get

| Piece | What it does |
| --- | --- |
| [AeroSpace](https://github.com/nikitabobko/AeroSpace) | Tiling window manager with its own workspaces. No SIP changes. Windows arrange themselves; you move with the keyboard. |
| [SketchyBar](https://github.com/FelixKratz/SketchyBar) | One solid capsule that floats with the same 8 px margin as the windows. Workspaces, focused app, CPU graph, Homebrew updates, Wi-Fi, battery, clock. |
| The island | On the built-in display the bar is placed so the hardware island sits in its vertical center. When a song starts, the island grows two black wings with its title, then closes again. A monitor has no island, so there a black capsule with the title grows in the middle of the bar and shrinks away. |
| The cat | One cat for all monitors. It wanders, plays with the island, hunts the mouse pointer, sleeps when you are away. See [below](#the-cat). |
| [JankyBorders](https://github.com/FelixKratz/JankyBorders) | A border around the focused window, in the same blue as the focused workspace. |
| [Ghostty](https://ghostty.org) | Terminal, Tokyo Night. The bar uses the terminal's background color, so they read as one surface. |
| Neovim | `.config/nvim/` |

## The bar

- **Workspaces from AeroSpace**, not from Mission Control. Each one shows the icons of the apps in it.
  The bar lists every workspace up to the last one in use, so being on 6 shows 1 to 6 and nothing after.
- **Each monitor shows its own workspaces.** 1 to 5 live on the main monitor, 6 to 9 on the second.
- **No polling for workspaces.** AeroSpace tells the bar when the focus changes (`on-focus-changed`).
- **The song title in the island.** Music and Spotify announce every song system-wide; the bar listens to
  that announcement and asks the apps nothing, so there is no Automation permission prompt.
- **Zen mode.** Click the clock to hide everything except the workspaces and the clock.
- **One place for sizes and one for colors**: the top of `sketchybarrc`, and `colors.sh`.

## The cat

![Every pose of the cat](docs/cat-poses.png)

It is a SketchyBar item whose picture and position are changed by a shell script
(`plugins/cat.sh`). The sprites are 16 x 12 grids of letters in `cat/make_sprites.py`, turned into PNG
files with no dependencies beyond Python 3.

| When | The cat |
| --- | --- |
| Left alone | Walks around the empty middle of the bar, blinks, grooms itself, naps |
| Near the island | Swats at it, or stands on its hind legs, scratches it and leans on it. Walking past, it disappears behind it. |
| The mouse pointer comes close | Trots after it, crouches, wiggles and pounces. If it catches it, it bolts. |
| No keyboard or mouse for a minute | Falls asleep until you come back, then wakes up with a jump |
| You click it while it sleeps | Wakes up |
| A song is playing | Bobs its head and swings its tail |
| The battery is under 20 % | Goes to the battery's side of the bar and meows |
| You plug in the charger | Jumps for joy |
| You work on another monitor | Runs to that side of the bar, leaps out, and drops into the other monitor's bar |

It is cheap to keep: it decides what to do once every 5 seconds and only animates in short bursts. The
pointer position and the idle time come from a tiny C program (`cat/pointer.c`) that needs no
permission and is compiled the first time the bar loads.

## Install

This is a manual setup; each step is one command. Paths assume the repo is at `~/dotfiles`.

```sh
xcode-select --install   # git, and the compiler the bar uses for its two small helpers
git clone https://github.com/Vicctor-Romero/dotfiles-macos.git ~/dotfiles
```

1. **Install the pieces.**

   ```sh
   brew install --cask nikitabobko/tap/aerospace
   brew tap FelixKratz/formulae
   brew install sketchybar borders jq switchaudio-osx
   brew install --cask ghostty font-hack-nerd-font font-sf-pro font-sketchybar-app-font
   ```

2. **Link the configs.** If one of these folders already exists, move it away first.

   ```sh
   mkdir -p ~/.config
   ln -s ~/dotfiles/.config/aerospace  ~/.config/aerospace
   ln -s ~/dotfiles/.config/sketchybar ~/.config/sketchybar
   ln -s ~/dotfiles/.config/borders    ~/.config/borders
   ln -s ~/dotfiles/.config/ghostty    ~/.config/ghostty
   ```

3. **Hide the native menu bar and the Dock.** System Settings → Control Center → Automatically hide and
   show the menu bar → Always. System Settings → Desktop & Dock → Automatically hide and show the Dock.

4. **Start everything.**

   ```sh
   open -a AeroSpace               # asks for the Accessibility permission; it starts at login from then on
   brew services start sketchybar
   brew services start borders
   ```

5. **If app icons show up as text** like `:music:`, the bar cannot see the icon font in `~/Library/Fonts`.
   Copy it to the system folder, and again after every upgrade of the font:

   ```sh
   sudo cp -X ~/Library/Fonts/sketchybar-app-font.ttf /Library/Fonts/
   ```

6. **The shell, optional.** The prompt ([Starship](https://starship.rs)), listings with icons (`eza`),
   suggestions and highlighting as you type, and [ranger](https://github.com/ranger/ranger) with icons
   and image previews. If you already have a `~/.zshrc`, move it away first.

   ```sh
   brew install starship eza ranger zsh-autosuggestions zsh-syntax-highlighting
   ln -s ~/dotfiles/.zshrc                ~/.zshrc
   ln -s ~/dotfiles/.config/starship.toml ~/.config/starship.toml
   ln -s ~/dotfiles/.config/ranger        ~/.config/ranger
   git clone https://github.com/alexanderjeurissen/ranger_devicons ~/.config/ranger/plugins/ranger_devicons
   ```

## Keys

AeroSpace's defaults, trimmed. `alt` is the Option key.

| Keys | Action |
| --- | --- |
| `alt` + `h` `j` `k` `l` | Focus the window to the left, below, above, right. Crosses to the other monitor at the edge. |
| `alt` + `shift` + `h` `j` `k` `l` | Move the window |
| `alt` + `1`…`9` | Go to a workspace |
| `alt` + `shift` + `1`…`9` | Send the window to a workspace |
| `alt` + `tab` | Back to the previous workspace |
| `alt` + `shift` + `tab` | Move the workspace to the next monitor |
| `alt` + `-` / `=` | Shrink or grow the window |
| `alt` + `/` / `,` | Tiles or accordion layout |
| `alt` + `q` | Close the window; quits the app if it was its last one |
| `alt` + `shift` + `;` | Service mode: then `esc` reloads the config, `r` resets the layout, `f` toggles floating, `backspace` closes every other window |

## Make it yours

| To change | Edit |
| --- | --- |
| Colors | `.config/sketchybar/colors.sh` (bar), `.config/borders/bordersrc` (window border), `.config/ghostty/config` (terminal theme) |
| Bar height, margin, corner radius | The variables at the top of `.config/sketchybar/sketchybarrc` |
| Gaps between windows | `gaps` in `.config/aerospace/aerospace.toml`. The top gap leaves room for the bar; keep them in step. |
| How the cat looks | `.config/sketchybar/cat/make_sprites.py`, then run it |
| How the cat behaves | The speeds, distances and timings at the top of `.config/sketchybar/plugins/cat.sh` |
| How long the song title stays | `SHOW_SECONDS` in `.config/sketchybar/items/music.sh` |

**On a Mac with a different notch or island**, four numbers were measured on one machine and will need
tuning: `ISLAND_STRIP` and `ISLAND_SHIFT` in `sketchybarrc`, and `ISLAND_WIDTH` and `ISLAND_HEIGHT` in
`items/music.sh` (`ISLAND_WIDTH` also in `plugins/cat.sh`). On a display without one, the bar is a plain
floating capsule, the cat has no island to play with, and the song title shows up in a capsule of its own.

## What is here

| Path | For |
| --- | --- |
| `.config/aerospace/` | Window manager: gaps, keys, which workspace goes on which monitor |
| `.config/sketchybar/` | The bar: `sketchybarrc`, `items/`, `plugins/`, the C helper for the CPU graph, and `cat/` |
| `.config/borders/` | Window border |
| `.config/ghostty/` | Terminal |
| `.config/starship.toml` | Prompt |
| `.config/ranger/` | File manager: icons, and image previews inside Ghostty |
| `.config/nvim/` | Neovim |
| `.config/git/ignore` | Global gitignore |
| `.zshrc` | Shell: completion, `eza` listings, the prompt, suggestions and highlighting |
| `docs/` | The pictures in this README |
