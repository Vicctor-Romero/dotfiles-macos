#!/bin/bash

source "$CONFIG_DIR/colors.sh"

update() {
  COLOR=$TRANSPARENT
  DRAWING=on
  if [ "$SELECTED" = "true" ]; then
    COLOR=$HIGHLIGHT_COLOR
  elif [ -z "$(sketchybar --query $NAME | jq -r '.label.value')" ]; then
    # Not focused and no windows (the label holds their icons): hide it
    DRAWING=off
  fi
  sketchybar --set $NAME drawing=$DRAWING \
             --animate sin 15 --set $NAME \
             icon.highlight=$SELECTED  \
             label.highlight=$SELECTED \
             background.color=$COLOR

  # space_windows.sh may have given this space windows between the check above
  # and the hide, which would leave an occupied space hidden. Look again.
  if [ "$DRAWING" = "off" ] && [ -n "$(sketchybar --query $NAME | jq -r '.label.value')" ]; then
    sketchybar --set $NAME drawing=on
  fi
}

set_space_label() {
  sketchybar --set $NAME icon="$@"
}

mouse_clicked() {
  if [ "$BUTTON" = "right" ]; then
    yabai -m space --destroy $SID
  else
    if [ "$MODIFIER" = "shift" ]; then
      SPACE_LABEL="$(osascript -e "return (text returned of (display dialog \"Give a name to space $NAME:\" default answer \"\" with icon note buttons {\"Cancel\", \"Continue\"} default button \"Continue\"))")"
      if [ $? -eq 0 ]; then
        if [ "$SPACE_LABEL" = "" ]; then
          set_space_label "${NAME:6}"
        else
          set_space_label "${NAME:6} ($SPACE_LABEL)"
        fi
      fi
    else
      yabai -m space --focus $SID 2>/dev/null
    fi
  fi
}

case "$SENDER" in
  "mouse.clicked") mouse_clicked
  ;;
  *) update
  ;;
esac
