#!/bin/bash

# Zen mode leaves only the spaces pill and the clock. Clicking the clock toggles it.
# Usage: zen.sh [on|off]; with no argument it toggles.

# Draws ($1=on) or hides ($1=off) everything zen mode removes, pills included:
# a pill whose items are all hidden would otherwise leave a stub behind.
show_rest() {
  sketchybar --set pill.app drawing=$1 \
             --set pill.status drawing=$1 \
             --set pill.cpu drawing=$1 \
             --set cpu.percent drawing=$1 \
             --set cpu.sys drawing=$1 \
             --set cpu.user drawing=$1 \
             --set cpu.pad drawing=$1 \
             --set '/gap\..*/' drawing=$1 \
             --set front_app drawing=$1 \
             --set cat drawing=$1 \
             --set wifi drawing=$1 \
             --set battery drawing=$1 \
             --set brew drawing=$1 \
             --set volume drawing=$1
}

case "$1" in
  on) show_rest off ;;
  off) show_rest on ;;
  *)
    if [ "$(sketchybar --query front_app | jq -r ".geometry.drawing")" = "on" ]; then
      show_rest off
    else
      show_rest on
    fi
    ;;
esac
