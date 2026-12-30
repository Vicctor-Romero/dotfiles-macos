#!/bin/bash

# Shows the title of the song that just started for a few seconds and hides it
# again (items/music.sh). On the built-in display it opens two wings out of the
# island; on every monitor without an island a capsule grows in the middle of
# the bar.
# Usage: music.sh <left wing width> <seconds open> <note width in the capsule>
#
# The song comes from the notification Music and Spotify post on every change,
# delivered here as JSON in $INFO. Nothing is asked from the apps themselves.

source "$CONFIG_DIR/colors.sh"

NOTE_WING=${1:-62}
SHOW_SECONDS=${2:-6}
CAPSULE_NOTE=${3:-34}
CAPSULE="$NAME.capsule"
# First line: playing or stopped. The cat reads it to know when to dance.
STATE_FILE="${TMPDIR:-/tmp}/sketchybar_music_state"
# The process that opened the title last; only that one may close it
OWNER_FILE="${TMPDIR:-/tmp}/sketchybar_music_owner"

# Sends the wings to the built-in display, the one macOS gives the display ID 1,
# and the capsule to all the others. Sets "island" and "monitors" to the display
# numbers each one got; empty means there is no such display.
place() {
  local all
  all="$(sketchybar --query displays)"
  island="$(jq -r '[.[] | select(.DirectDisplayID == 1) | ."arrangement-id"] | join(",")' <<< "$all")"
  monitors="$(jq -r '[.[] | select(.DirectDisplayID != 1) | ."arrangement-id"] | join(",")' <<< "$all")"
  if [ -n "$island" ]; then
    sketchybar --set "$NAME" display="$island"
  else
    sketchybar --set "$NAME" drawing=off
  fi
  if [ -n "$monitors" ]; then
    sketchybar --set "$CAPSULE" display="$monitors"
  else
    sketchybar --set "$CAPSULE" drawing=off
  fi
}

mine() {
  [ "$(cat "$OWNER_FILE" 2>/dev/null)" = "$$" ]
}

# width_of <item>: how wide it is drawn. Only the entry of a display it is
# drawn on is real; the others say -9999.
width_of() {
  local width
  width="$(sketchybar --query "$1" | jq -r '.bounding_rects | to_entries[] | select(.value.origin[0] > -9000) | .value.size[0] | floor' | head -1)"
  case "$width" in ''|*[!0-9]*) width=200 ;; esac
  echo "$width"
}

close_title() {
  sketchybar --animate tanh 20                                               \
             --set "$NAME" icon.width=0 label.width=0 padding_left=0         \
                           icon.color=$TRANSPARENT label.color=$TRANSPARENT  \
             --set "$CAPSULE" icon.width=0 label.width=0                     \
                              icon.color=$TRANSPARENT label.color=$TRANSPARENT
  sleep 0.5
  # Unless another song opened it again in the meantime
  mine && sketchybar --set "$NAME" drawing=off --set "$CAPSULE" drawing=off
}

# show <title>
show() {
  local title=$1 wing=0 capsule=0
  local open=(--animate tanh 20)
  echo "$$" > "$OWNER_FILE"
  place

  # Lay the title out invisibly to learn how much room it takes
  [ -n "$island" ] &&
    sketchybar --set "$NAME" drawing=on background.drawing=off                 \
                             icon.color=$TRANSPARENT label.color=$TRANSPARENT  \
                             icon.width=0 padding_left=0                       \
                             label="$title" label.width=dynamic
  [ -n "$monitors" ] &&
    sketchybar --set "$CAPSULE" drawing=on background.drawing=off                 \
                                icon.color=$TRANSPARENT label.color=$TRANSPARENT  \
                                icon.width=0                                      \
                                label="$title" label.width=dynamic
  sleep 0.15
  [ -n "$island" ] && wing="$(width_of "$NAME")"
  [ -n "$monitors" ] && capsule="$(width_of "$CAPSULE")"
  # Another song came in while measuring: leave the title to it
  mine || return

  # The wings are centered on the screen. The left padding makes up for them
  # being unequal, so the gap between note and title stays under the island.
  if [ -n "$island" ]; then
    sketchybar --set "$NAME" label.width=0 background.drawing=on
    open+=(--set "$NAME" icon.width="$NOTE_WING" label.width="$wing"
           padding_left=$((wing - NOTE_WING))
           icon.color=$MAGENTA label.color=$WHITE)
  fi
  # The capsule has nothing to go around: it just grows from the middle
  if [ -n "$monitors" ]; then
    sketchybar --set "$CAPSULE" label.width=0 background.drawing=on
    open+=(--set "$CAPSULE" icon.width="$CAPSULE_NOTE" label.width="$capsule"
           icon.color=$MAGENTA label.color=$WHITE)
  fi
  [ "${#open[@]}" -gt 3 ] && sketchybar "${open[@]}"

  sleep "$SHOW_SECONDS"
  mine && close_title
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
      close_title
    fi
    ;;
  *)
    # The bar was just loaded or a display changed
    place
    ;;
esac
