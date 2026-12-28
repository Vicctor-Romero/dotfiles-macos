#!/bin/bash

source "$CONFIG_DIR/colors.sh"

COUNT="$(brew outdated | wc -l | tr -d ' ')"

COLOR=$WHITE

if [ "$COUNT" = "0" ]; then
  COUNT=􀆅
fi

sketchybar --set $NAME label=$COUNT icon.color=$COLOR
