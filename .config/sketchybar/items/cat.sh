#!/bin/bash

# A pixel cat that wanders in the empty middle of the bar. It is anchored to the
# right edge of the island area (position e) and moves with its left padding.
# Sprites: cat/*.png, drawn by cat/make_sprites.py. Behavior: plugins/cat.sh.

CAT_HEIGHT=24 # points; the sprites are 64 x 48 pixels drawn at half scale

# Build the program that tells the cat where the mouse pointer is
if [ ! -x "$CONFIG_DIR/cat/pointer" ]; then
  clang -O2 -framework ApplicationServices "$CONFIG_DIR/cat/pointer.c" -o "$CONFIG_DIR/cat/pointer"
fi

CAT_FLOOR=$(((CAT_HEIGHT - BAR_HEIGHT) / 2)) # y offset that stands the cat on the bottom edge of the bar

# There is one cat. It starts on the monitor that has the focus and moves to
# another one on its own (plugins/cat.sh).
CAT_DISPLAY="$(aerospace list-monitors --focused --format '%{monitor-appkit-nsscreen-screens-id}' 2>/dev/null)"

cat=(
  width=32
  padding_left=-250
  padding_right=0
  icon.drawing=off
  label.drawing=off
  background.drawing=on
  background.color=$TRANSPARENT
  background.height=$CAT_HEIGHT
  background.corner_radius=0
  background.image="$CONFIG_DIR/cat/sit_r.png"
  background.image.scale=0.5
  background.image.drawing=on
  y_offset=$CAT_FLOOR
  display=${CAT_DISPLAY:-1}
  update_freq=5
  updates=when_shown
  script="$PLUGIN_DIR/cat.sh $CAT_FLOOR"
)

sketchybar --add item cat e        \
           --set cat "${cat[@]}"   \
           --subscribe cat mouse.entered mouse.entered.global mouse.clicked front_app_switched power_source_change display_change
