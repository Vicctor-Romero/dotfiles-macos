#!/bin/bash

calendar=(
  icon.font="$FONT:Medium:12.0"
  icon.color=$GREY
  icon.padding_left=12
  icon.padding_right=4
  label.font="$FONT:Semibold:13.0"
  label.padding_right=12
  padding_left=0
  padding_right=0
  update_freq=30
  script="$PLUGIN_DIR/calendar.sh"
  click_script="$PLUGIN_DIR/zen.sh"
)

sketchybar --add item calendar right       \
           --set calendar "${calendar[@]}" \
           --subscribe calendar system_woke
