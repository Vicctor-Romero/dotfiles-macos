#!/bin/bash

if [ "$SENDER" = "space_windows_change" ]; then
  space="$(echo "$INFO" | jq -r '.space')"
  apps="$(echo "$INFO" | jq -r '.apps | keys[]')"

  icon_strip=""
  if [ "${apps}" != "" ]; then
    while read -r app
    do
      icon_strip+=" $($CONFIG_DIR/plugins/icon_map.sh "$app")"
    done <<< "${apps}"
  fi

  if [ -n "$icon_strip" ]; then
    sketchybar --set space.$space drawing=on label.drawing=on \
               --animate sin 10 --set space.$space label="$icon_strip"
  else
    # Empty space: keep it only while it is the focused one
    FOCUSED="$(sketchybar --query space.$space | jq -r '.icon.highlight')"
    sketchybar --set space.$space label="" label.drawing=off drawing="$FOCUSED"
  fi
fi
