#!/bin/bash

update() {
  source "$CONFIG_DIR/icons.sh"
  # ponytail: the airport tool is gone and macOS redacts the SSID from scripts (it needs
  # Location permission), so show the first preferred network, i.e. the last one joined.
  # Wrong after switching between already-known networks; a Shortcuts-based lookup fixes that.
  SSID="$(networksetup -listpreferredwirelessnetworks en0 | sed -n '2s/^[[:space:]]*//p')"
  IP="$(ipconfig getifaddr en0)"

  ICON="$([ -n "$IP" ] && echo "$WIFI_CONNECTED" || echo "$WIFI_DISCONNECTED")"
  LABEL="$([ -n "$IP" ] && echo "$SSID ($IP)" || echo "Disconnected")"

  sketchybar --set $NAME icon="$ICON" label="$LABEL"
}

click() {
  CURRENT_WIDTH="$(sketchybar --query $NAME | jq -r .label.width)"

  WIDTH=0
  if [ "$CURRENT_WIDTH" -eq "0" ]; then
    WIDTH=dynamic
  fi

  sketchybar --animate sin 20 --set $NAME label.width="$WIDTH"
}

case "$SENDER" in
  "wifi_change") update
  ;;
  "mouse.clicked") click
  ;;
esac
