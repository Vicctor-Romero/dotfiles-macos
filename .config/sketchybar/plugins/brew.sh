#!/bin/bash

source "$CONFIG_DIR/colors.sh"

# sketchybar starts scripts with SIGCHLD ignored, which makes "brew outdated" crash
# while checking casks and print nothing. Restore the default before running it.
COUNT="$(perl -e '$SIG{CHLD}="DEFAULT"; exec @ARGV' brew outdated | wc -l | tr -d ' ')"

COLOR=$ORANGE

if [ "$COUNT" = "0" ]; then
  COUNT=􀆅
fi

sketchybar --set $NAME label=$COUNT icon.color=$COLOR
