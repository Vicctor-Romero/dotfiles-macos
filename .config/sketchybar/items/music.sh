#!/bin/bash

# The title of the song that just started, shown for a few seconds as two black
# wings growing out of the hardware island: a short one with a note on the left,
# the title on the right. On this display black pixels are switched off, so the
# wings and the island read as one shape.
#
# A monitor has no island, so there one appears: a black capsule in the middle
# of the bar that grows out of nothing with the note and the title, and shrinks
# away again.
# Behavior: plugins/music.sh.

NOTE_WING=62     # width of the left wing when open, from the island's center
SHOW_SECONDS=6   # how long the wings stay open
ISLAND_HEIGHT=32 # height of the black shape; match it to the island
ISLAND_WIDTH=59  # the note and the title start this far apart, clear of the island
CAPSULE_NOTE=34  # width the note takes in the capsule shown on monitors

music=(
  drawing=off
  padding_left=0
  padding_right=0
  scroll_texts=off
  icon=􀑪
  icon.font="$FONT:Medium:12.0"
  icon.color=$TRANSPARENT
  icon.width=0
  icon.align=right
  icon.padding_left=12
  icon.padding_right=$((ISLAND_WIDTH / 2 + 7))
  label.font="$FONT:Semibold:12.0"
  label.color=$TRANSPARENT
  label.width=0
  label.align=left
  label.max_chars=32
  label.padding_left=$((ISLAND_WIDTH / 2 + 7))
  label.padding_right=14
  background.drawing=on
  background.color=0xff000000
  background.height=$ISLAND_HEIGHT
  background.corner_radius=$((ISLAND_HEIGHT / 2))
  updates=on
  script="$PLUGIN_DIR/music.sh $NOTE_WING $SHOW_SECONDS $CAPSULE_NOTE"
  click_script="open -a Music"
)

# The island that appears on monitors; plugins/music.sh drives it through the
# item above
music_capsule=(
  drawing=off
  padding_left=0
  padding_right=0
  scroll_texts=off
  icon=􀑪
  icon.font="$FONT:Medium:12.0"
  icon.color=$TRANSPARENT
  icon.width=0
  icon.align=right
  icon.padding_left=14
  icon.padding_right=8
  label.font="$FONT:Semibold:12.0"
  label.color=$TRANSPARENT
  label.width=0
  label.align=left
  label.max_chars=32
  label.padding_left=0
  label.padding_right=16
  background.drawing=on
  background.color=0xff000000
  background.height=$ISLAND_HEIGHT
  background.corner_radius=$((ISLAND_HEIGHT / 2))
  updates=off
  click_script="open -a Music"
)

# Music and Spotify announce every song and every play or pause system-wide
sketchybar --add event music_app_change com.apple.Music.playerInfo           \
           --add event spotify_change com.spotify.client.PlaybackStateChanged \
           --add item music center                                             \
           --set music "${music[@]}"                                           \
           --subscribe music music_app_change spotify_change display_change  \
           --add item music.capsule center                                     \
           --set music.capsule "${music_capsule[@]}"
