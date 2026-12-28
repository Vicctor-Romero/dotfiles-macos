#!/bin/bash

# icon_map.sh is the unmodified file from the sketchybar-app-font release that
# matches the installed font (v2.0.45); replace it when the font is upgraded.
source "$CONFIG_DIR/plugins/icon_map.sh"

# Glyph for an app. Apps the font has no icon for borrow the closest one here,
# so icon_map.sh can be swapped for a newer release without losing them.
app_icon() {
  case "$1" in
    "Aeri" | "ytm-rs") icon_result=":youtube_music:" ;;
    "Petrichor") icon_result=":music:" ;;
    "Antigravity") icon_result=":code:" ;;
    "rustyfiles") icon_result=":finder:" ;;
    "Amazon Kindle") icon_result=":book:" ;;
    *) __icon_map "$1" ;;
  esac
}

if [ "$SENDER" = "space_windows_change" ]; then
  space="$(echo "$INFO" | jq -r '.space')"
  apps="$(echo "$INFO" | jq -r '.apps | keys[]')"

  icon_strip=""
  if [ "${apps}" != "" ]; then
    while read -r app
    do
      app_icon "$app"
      icon_strip+=" $icon_result"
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
