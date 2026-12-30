#!/bin/bash

volume_slider=(
  script="$PLUGIN_DIR/volume.sh"
  updates=on
  label.drawing=off
  icon.drawing=off
  slider.highlight_color=$CYAN
  slider.background.height=5
  slider.background.corner_radius=3
  slider.background.color=$TRACK_COLOR
  slider.knob=􀀁
  slider.knob.drawing=on
)

# No icon: the slider slides out on its own for a moment when the volume changes
sketchybar --add slider volume right            \
           --set volume "${volume_slider[@]}"   \
           --subscribe volume volume_change     \
                              mouse.clicked
