#!/bin/bash

# Redraws the workspace items (space.N) from AeroSpace's current state:
#  - a workspace is drawn while it is visible on a monitor or has windows,
#    and only on the bar of the monitor it lives on
#  - its label holds the icons of the apps on it
#  - the focused workspace is a solid blue block with dark text; a workspace
#    visible on another monitor has regular text; the rest is muted
# One run updates every workspace, so it does not matter which event started it.

source "$CONFIG_DIR/colors.sh"

# icon_map.sh is the unmodified file from the sketchybar-app-font release that
# matches the installed font (v2.0.45); replace it when the font is upgraded.
source "$CONFIG_DIR/plugins/icon_map.sh"

# Glyph for an app. Apps the font has no icon for borrow the closest one here,
# so icon_map.sh can be swapped for a newer release without losing them.
# AeroSpace reports localized app names, hence the Spanish names of system apps.
app_icon() {
  case "$1" in
    "Aeri" | "ytm-rs") icon_result=":youtube_music:" ;;
    "Petrichor") icon_result=":music:" ;;
    "Antigravity") icon_result=":code:" ;;
    "rustyfiles") icon_result=":finder:" ;;
    "Amazon Kindle") icon_result=":book:" ;;
    "Música") icon_result=":music:" ;;
    "Configuración del Sistema") icon_result=":gear:" ;;
    "Calendario") icon_result=":calendar:" ;;
    "Notas") icon_result=":notes:" ;;
    "Mensajes") icon_result=":messages:" ;;
    "Recordatorios") icon_result=":reminders:" ;;
    "Mapas") icon_result=":maps:" ;;
    "Vista Previa") icon_result=":preview:" ;;
    "Calculadora") icon_result=":calculator:" ;;
    "Monitor de Actividad") icon_result=":activity_monitor:" ;;
    *) __icon_map "$1" ;;
  esac
}

# One line per workspace: name|monitor|visible|focused
# The monitor is the NSScreen index, which is the number sketchybar calls a display.
workspaces="$(aerospace list-workspaces --monitor all --format \
  '%{workspace}|%{monitor-appkit-nsscreen-screens-id}|%{workspace-is-visible}|%{workspace-is-focused}' 2>/dev/null)"

# AeroSpace is not running or not answering: leave the bar as it is
[ -z "$workspaces" ] && exit 0

windows="$(aerospace list-windows --all --format '%{workspace}|%{app-name}' 2>/dev/null)"
sids="$(sketchybar --query bar | jq -r '.items[] | select(startswith("space.")) | ltrimstr("space.")')"

plain=()    # applied at once
animated=() # applied with an animation

# First pass: collect what is known about each workspace, and remember for each
# monitor the last workspace that is in use (on screen or holding a window).
names=()
monitors=()
strips=()
texts=()
chips=()
last_used=() # indexed by monitor number; position in the arrays above

for sid in $sids
do
  monitor=""
  is_visible=off
  chip=$TRANSPARENT
  text=$GREY
  while IFS='|' read -r workspace ws_monitor ws_visible ws_focused
  do
    [ "$workspace" = "$sid" ] || continue
    monitor="$ws_monitor"
    [ "$ws_visible" = "true" ] && is_visible=on && text=$WHITE
    [ "$ws_focused" = "true" ] && chip=$BLUE && text=$INK
  done <<< "$workspaces"

  # One icon per app on this workspace
  icon_strip=""
  seen="|"
  while IFS='|' read -r workspace app
  do
    [ "$workspace" = "$sid" ] || continue
    case "$seen" in *"|$app|"*) continue ;; esac
    seen+="$app|"
    app_icon "$app"
    icon_strip+=" $icon_result"
  done <<< "$windows"

  position=${#names[@]}
  names+=("$sid")
  monitors+=("$monitor")
  strips+=("$icon_strip")
  texts+=("$text")
  chips+=("$chip")

  if [ -n "$monitor" ] && { [ "$is_visible" = on ] || [ -n "$icon_strip" ]; }; then
    last_used[$monitor]=$position
  fi
done

# Second pass: on each monitor show every workspace up to the last one in use,
# the empty ones in between included. Being on 6 shows 1 to 6.
for position in "${!names[@]}"
do
  sid=${names[$position]}
  monitor=${monitors[$position]}
  icon_strip=${strips[$position]}

  # AeroSpace does not know this workspace: hide its item
  if [ -z "$monitor" ]; then
    plain+=(--set space.$sid drawing=off)
    continue
  fi

  shown=off
  [ "$position" -le "${last_used[$monitor]:--1}" ] && shown=on
  icons=off
  [ -n "$icon_strip" ] && icons=on

  # Each workspace shows only on the bar of the monitor it lives on
  plain+=(--set space.$sid display=$monitor drawing=$shown label.drawing=$icons)

  animated+=(--set space.$sid label="$icon_strip"              \
                               icon.color=${texts[$position]}   \
                               label.color=${texts[$position]}  \
                               background.color=${chips[$position]})
done

[ ${#plain[@]} -eq 0 ] && exit 0

sketchybar "${plain[@]}" --animate sin 10 "${animated[@]}"
