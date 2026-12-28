#!/bin/sh
# Sets up a new Mac like the previous one:  ./install.sh
# Safe to re-run; anything already done is skipped.
set -eu
cd "$(dirname "$0")"
DOT=$(pwd)

# 1. Homebrew and everything in the Brewfile (apps, fonts, sketchybar, yabai, skhd...)
[ -x /opt/homebrew/bin/brew ] || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle --file="$DOT/Brewfile"

# 2. Oh My Zsh + powerlevel10k theme (loaded by .zshrc)
[ -d ~/.oh-my-zsh ] || git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh ~/.oh-my-zsh
[ -d ~/.oh-my-zsh/custom/themes/powerlevel10k ] || git clone --depth=1 https://github.com/romkatv/powerlevel10k ~/.oh-my-zsh/custom/themes/powerlevel10k

# 3. Symlinks: ~/.zshrc -> this repo, etc. Anything already there is kept as .bak
mkdir -p ~/.config
for f in .zshrc .p10k.zsh .yabairc .skhdrc \
         .config/sketchybar .config/borders .config/nvim .config/neofetch .config/git; do
  if [ -e ~/"$f" ] && [ ! -L ~/"$f" ]; then
    mv ~/"$f" ~/"$f.bak.$(date +%s)"
  fi
  ln -sfn "$DOT/$f" ~/"$f"
done

echo "Done. Manual steps left: see README (permissions, SIP and services)."
