#!/bin/bash

# AeroSpace workspaces. These are plain items, not sketchybar "space" components:
# those follow the macOS (Mission Control) spaces, which AeroSpace does not use.
# Left click focuses the workspace.
# A workspace is only drawn while it is visible or has windows; see plugins/space_windows.sh.

# Keep in sync with persistent-workspaces in ~/.config/aerospace/aerospace.toml
WORKSPACES=("1" "2" "3" "4" "5" "6" "7" "8" "9")

for sid in "${WORKSPACES[@]}"
do
  space=(
    icon="$sid"
    icon.padding_left=11
    icon.padding_right=11
    icon.font="$FONT:Semibold:13.0"
    icon.color=$GREY
    padding_left=0
    padding_right=0
    label.drawing=off
    label.padding_left=-3
    label.padding_right=11
    label.color=$GREY
    label.font="sketchybar-app-font:Regular:14.0"
    label.y_offset=-1
    background.color=$TRANSPARENT
    background.drawing=on
    background.height=$BAR_HEIGHT # the focused workspace is a block as tall as the bar
    background.corner_radius=0
    drawing=off
    click_script="aerospace workspace $sid"
  )

  sketchybar --add item space.$sid left \
             --set space.$sid "${space[@]}"
done

# Invisible item that owns the script redrawing every workspace at once.
# aerospace_workspace_change is sent by AeroSpace (on-focus-changed in aerospace.toml);
# space_windows_change is sketchybar's own event for windows opening and closing.
spaces_updater=(
  drawing=off
  updates=on
  script="$PLUGIN_DIR/space_windows.sh"
)

sketchybar --add event aerospace_workspace_change                \
           --add item spaces_updater left                        \
           --set spaces_updater "${spaces_updater[@]}"           \
           --subscribe spaces_updater aerospace_workspace_change \
                                      space_windows_change       \
                                      display_change             \
                                      system_woke
