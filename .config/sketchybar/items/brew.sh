#!/bin/bash

# Trigger the brew_udpate event when brew update or upgrade is run from cmdline
# e.g. via function in .zshrc

brew=(
  icon=􀐛
  icon.color=$ORANGE
  label=?
  label.padding_right=12
  padding_right=0
  script="$PLUGIN_DIR/brew.sh"
  update_freq=3600
)

sketchybar --add event brew_update \
           --add item brew right   \
           --set brew "${brew[@]}" \
           --subscribe brew brew_update

