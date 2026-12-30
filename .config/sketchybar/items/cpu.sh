#!/bin/bash

# The helper also pushes the busiest process name into cpu.top; it is too small
# to read at this size, so the item exists only to receive it.
cpu_top=(
  drawing=off
)

cpu_percent=(
  label.font="$FONT:Semibold:12"
  label=CPU
  label.padding_right=12
  padding_right=0
  width=46
  label.align=right
  icon.drawing=off
  update_freq=4
  mach_helper="$HELPER"
)

cpu_sys=(
  width=0
  graph.color=$RED
  graph.fill_color=$RED
  label.drawing=off
  icon.drawing=off
  background.height=$((PILL_HEIGHT - 12))
  background.drawing=on
  background.color=$TRANSPARENT
)

cpu_user=(
  graph.color=$GREEN
  graph.fill_color=0x559ece6a
  label.drawing=off
  icon.drawing=off
  padding_left=12
  background.height=$((PILL_HEIGHT - 12))
  background.drawing=on
  background.color=$TRANSPARENT
)

# Empty item at the pill's left end. The padding of a pill's outermost item falls
# outside the pill; with this item in front, the graph's padding_left counts as
# space inside the pill and keeps the graph clear of the rounded end.
cpu_pad=(
  width=2
  icon.drawing=off
  label.drawing=off
  padding_left=0
  padding_right=0
)

sketchybar --add item cpu.top right              \
           --set cpu.top "${cpu_top[@]}"         \
                                                 \
           --add item cpu.percent right          \
           --set cpu.percent "${cpu_percent[@]}" \
                                                 \
           --add graph cpu.sys right 44          \
           --set cpu.sys "${cpu_sys[@]}"         \
                                                 \
           --add graph cpu.user right 44         \
           --set cpu.user "${cpu_user[@]}"       \
                                                 \
           --add item cpu.pad right              \
           --set cpu.pad "${cpu_pad[@]}"
