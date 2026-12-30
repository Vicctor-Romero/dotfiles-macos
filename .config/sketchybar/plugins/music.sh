#!/bin/bash

# Opens the island's wings (items/music.sh) for a few seconds when a song
# starts, showing its title, and closes them again.
# Usage: music.sh <left wing width> <seconds open>
#
# The song comes from the notification Music and Spotify post on every change,
# delivered here as JSON in $INFO. Nothing is asked from the apps themselves.

source "$CONFIG_DIR/colors.sh"

NOTE_WING=${1:-62}
SHOW_SECONDS=${2:-6}
# First line: playing or stopped. The cat reads it to know when to dance.
STATE_FILE="${TMPDIR:-/tmp}/sketchybar_music_state"
# The process that opened the wings last; only that one may close them
OWNER_FILE="${TMPDIR:-/tmp}/sketchybar_music_owner"

# The wings only make sense around the island, so the item lives on the
# built-in display: the one macOS gives the display ID 1.
place() {
  local builtin
  builtin="$(sketchybar --query displays | jq -r '.[] | select(.DirectDisplayID == 1) | ."arrangement-id"')"
  if [ -n "$builtin" ]; then
    sketchybar --set "$NAME" display="$builtin"
    return 0
  fi
  sketchybar --set "$NAME" drawing=off
  return 1
}

mine() {
  [ "$(cat "$OWNER_FILE" 2>/dev/null)" = "$$" ]
}

close_wings() {
  sketchybar --animate tanh 20                                               \
             --set "$NAME" icon.width=0 label.width=0 padding_left=0         \
                           icon.color=$TRANSPARENT label.color=$TRANSPARENT
  sleep 0.5
  # Unless another song opened them again in the meantime
  mine && sketchybar --set "$NAME" drawing=off
}

# show <title>
show() {
  local title=$1 width
  echo "$$" > "$OWNER_FILE"
  place || return

  # Lay the title out invisibly to learn how wide the right wing has to be
  sketchybar --set "$NAME" drawing=on background.drawing=off                 \
                           icon.color=$TRANSPARENT label.color=$TRANSPARENT  \
                           icon.width=0 padding_left=0                       \
                           label="$title" label.width=dynamic
  sleep 0.15
  # Only the entry of the display it is drawn on is real; the others say -9999
  width="$(sketchybar --query "$NAME" | jq -r '.bounding_rects | to_entries[] | select(.value.origin[0] > -9000) | .value.size[0] | floor' | head -1)"
  case "$width" in ''|*[!0-9]*) width=200 ;; esac
  # Another song came in while measuring: leave the wings to it
  mine || return

  # The item is centered on the screen. The left padding makes up for the wings
  # being unequal, so the gap between note and title stays under the island.
  sketchybar --set "$NAME" label.width=0 background.drawing=on                \
             --animate tanh 20                                                \
             --set "$NAME" icon.width="$NOTE_WING" label.width="$width"       \
                           padding_left=$((width - NOTE_WING))                \
                           icon.color=$MAGENTA label.color=$WHITE

  sleep "$SHOW_SECONDS"
  mine && close_wings
}

case "$SENDER" in
  music_app_change|spotify_change)
    state="$(jq -r '."Player State" // empty' <<< "$INFO")"
    title="$(jq -r '.Name // empty' <<< "$INFO")"
    # A straight double quote in the title would break what sketchybar reports back
    title="${title//\"/”}"
    if [ "$state" = "Playing" ] && [ -n "$title" ]; then
      echo playing > "$STATE_FILE"
      show "$title"
    else
      echo stopped > "$STATE_FILE"
      echo "$$" > "$OWNER_FILE"
      close_wings
    fi
    ;;
  *)
    # The bar was just loaded or a display changed
    place
    ;;
esac
