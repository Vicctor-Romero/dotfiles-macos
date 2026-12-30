#!/bin/bash

# Behavior of the pixel cat (items/cat.sh). The item is anchored next to the
# island, so nothing else in the bar pushes it around. The cat moves by animating
# the item's left padding (negative = left of the anchor), and changes pose by
# swapping its background image.
#
# - Every few seconds it picks something to do: walk somewhere, blink, go and
#   play with the hardware island (swat it, or stand up, scratch and lean on
#   it), groom itself, or curl up and sleep.
# - Awake, it hunts the mouse pointer when it comes close: it trots after it,
#   crouches, wiggles and pounces. If it gets a paw on it, it bolts.
# - Asleep, a click wakes it up with a jump.
# - When nobody touches the keyboard or the mouse for a while it dozes off, and
#   it wakes up when they come back.
# - When the focused app's name grows over it, it steps out of the way.
# - While a song plays it bobs its head and swings its tail.
# - There is one cat for all the monitors. It lives on one at a time and moves
#   to another by running to that side of the bar and leaping out; it tends to
#   follow the monitor that has the focus.
# - When the battery runs low it goes to the battery's side of the bar and
#   meows for food; when the charger is plugged in it jumps for joy.

# Usage: cat.sh <floor>   the item's y offset when the cat stands on the bar's bottom edge

CAT_DIR="$CONFIG_DIR/cat"
floor=${1:--7}
STATE_FILE="${TMPDIR:-/tmp}/sketchybar_cat_state" # one line: mood facing bored_until
LOCK_DIR="${TMPDIR:-/tmp}/sketchybar_cat_lock"

CAT_WIDTH=32    # points
ROOM=12         # space kept to the items on both sides
WALK_SPEED=45   # points per second
RUN_SPEED=170   # points per second
ISLAND_WIDTH=59 # points; the hardware island of the built-in display
HUNT_BELOW=70   # the cat notices the pointer up to this many points below the bar
HUNT_SECONDS=18 # after this long without a catch it loses interest
IDLE_SLEEP=60   # seconds without keyboard or mouse before the cat dozes off
IDLE_QUIET=600  # after this long it stops snoring too: nobody is watching
LOW_BATTERY=20  # percent; below this, on battery power, the cat begs for food

# Only one action at a time: a walk takes several seconds. The lock holds the
# id of the script that took it, and counts as abandoned only once that script
# is gone. A click is worth waiting for; anything else is dropped while the cat
# is busy.
take_lock() {
  local owner
  if mkdir "$LOCK_DIR" 2>/dev/null; then
    echo "$$" > "$LOCK_DIR/pid"
    return 0
  fi
  owner="$(cat "$LOCK_DIR/pid" 2>/dev/null)"
  if [ -z "$owner" ]; then
    # Taken this instant, the id not written yet: look again
    sleep 0.2
    owner="$(cat "$LOCK_DIR/pid" 2>/dev/null)"
  fi
  [ -n "$owner" ] && kill -0 "$owner" 2>/dev/null && return 1
  rm -rf "$LOCK_DIR"
  mkdir "$LOCK_DIR" 2>/dev/null || return 1
  echo "$$" > "$LOCK_DIR/pid"
}

tries=1
[ "$SENDER" = "mouse.clicked" ] && tries=40
until take_lock
do
  tries=$((tries - 1))
  [ "$tries" -le 0 ] && exit 0
  sleep 0.1
done
trap '[ "$(cat "$LOCK_DIR/pid" 2>/dev/null)" = "$$" ] && rm -rf "$LOCK_DIR"' EXIT

mood=awake
facing=r
bored_until=0 # time (seconds since 1970) until which the timer ignores the pointer
[ -f "$STATE_FILE" ] && read -r mood facing bored_until < "$STATE_FILE"
# awake, asleep (a nap of its own) or dozing (asleep because nobody is around)
case "$mood" in awake|asleep|dozing) ;; *) mood=awake ;; esac
case "$facing" in l|r) ;; *) facing=r ;; esac
case "$bored_until" in ''|*[!0-9]*) bored_until=0 ;; esac

save() {
  echo "$mood $facing $bored_until" > "$STATE_FILE"
}

pose() {
  sketchybar --set "$NAME" background.image="$CAT_DIR/$1_$facing.png"
}

# sketchybar reports where an item is with one entry per display, and on the
# displays the item is not drawn on, the entry is still there with -9999 as its
# position. So "the first entry" is not "where the item is".

# rect_of <item>: "x y width height" of the item on the cat's display, in screen
# points; prints nothing when the item is not drawn there
rect_of() {
  sketchybar --query "$1" 2>/dev/null | jq -r --arg k "display-$display" \
    '.bounding_rects[$k] // empty | select(.origin[0] > -9000)
     | "\(.origin[0] | floor) \(.origin[1] | floor) \(.size[0] | floor) \(.size[1] | floor)"' 2>/dev/null
}

# Sets: pad    current left padding, the cat's position
#       base   screen x of the cat when its padding is 0
#       low    smallest padding that keeps the cat clear of the left items
#       high   largest padding that keeps the cat clear of the right items
#       island screen x of the island's center; empty on a display without one
#       top, bottom  screen y of the bar's edges
#       display   number of the display the cat is on
#       displays  one line per connected display: "number x" (x of its left edge)
# Returns 1 when there is nothing to measure (the cat is hidden, or there is no
# room for it) and 2 when the cat is on a display that is no longer there.
measure() {
  local info rect x y w h
  displays="$(sketchybar --query displays | jq -r '.[] | "\(.["arrangement-id"]) \(.frame.x | floor)"')"
  info="$(sketchybar --query "$NAME")"
  [ "$(jq -r '.geometry.drawing' <<< "$info")" = on ] || return 1
  pad="$(jq -r '.geometry.padding_left' <<< "$info")"
  rect="$(jq -r '.bounding_rects | to_entries[] | select(.value.origin[0] > -9000)
    | "\(.key | ltrimstr("display-")) \(.value.origin[0] | floor) \(.value.origin[1] | floor) \(.value.size[1] | floor)"' <<< "$info" | head -1)"
  [ -z "$rect" ] && return 2
  read -r display x y h <<< "$rect"
  base=$((x - pad))
  top=$y
  bottom=$((y + h))

  read -r x y w h <<< "$(rect_of pill.cpu)"
  [ -z "$x" ] && return 1
  high=$((x - ROOM - CAT_WIDTH - base))

  # The app name is drawn only on the monitor with the focus; elsewhere the
  # left group ends at the line after the workspaces
  rect="$(rect_of front_app)"
  [ -z "$rect" ] && rect="$(rect_of gap.1)"
  [ -z "$rect" ] && return 1
  read -r x y w h <<< "$rect"
  low=$((x + w + ROOM - base))
  [ "$high" -le "$low" ] && return 1

  # The built-in display is the one macOS gives the display ID 1
  island="$(sketchybar --query displays | jq -r --argjson d "$display" \
    '.[] | select(.["arrangement-id"] == $d and .DirectDisplayID == 1) | .frame.x + .frame.w / 2 | floor')"
  return 0
}

# The cat's display is gone: put it on the one with the focus, standing on the
# bar, where the next tick will find it
go_home() {
  local focused
  focused="$(aerospace list-monitors --focused --format '%{monitor-appkit-nsscreen-screens-id}' 2>/dev/null)"
  sketchybar --set "$NAME" display="${focused:-1}" padding_left=-250 y_offset="$floor"
  mood=awake
  pose sit
}

# walk_to <padding> <speed>: moves there, switching between the two walking frames
walk_to() {
  local target=$1 speed=$2 distance frames steps pause i
  [ "$target" -gt "$high" ] && target=$high
  [ "$target" -lt "$low" ] && target=$low
  distance=$((target - pad))
  [ "$distance" -eq 0 ] && return
  if [ "$distance" -lt 0 ]; then
    facing=l
    distance=$((-distance))
  else
    facing=r
  fi
  # Further than its whole territory is wide: something moved the cat far away.
  # Put it there instead of walking for minutes.
  if [ "$distance" -gt $((high - low)) ]; then
    sketchybar --set "$NAME" padding_left="$target"
    pad=$target
    pose sit
    return
  fi
  frames=$((distance * 60 / speed)) # sketchybar animates at 60 frames per second
  [ "$frames" -lt 1 ] && frames=1
  if [ "$speed" -ge "$RUN_SPEED" ]; then pause=0.07; steps=$((distance * 100 / speed / 8)); else pause=0.14; steps=$((distance * 100 / speed / 15)); fi
  sketchybar --animate linear "$frames" --set "$NAME" padding_left="$target"
  i=0
  while [ "$i" -lt "$steps" ]
  do
    pose "walk$((i % 2 + 1))"
    sleep "$pause"
    i=$((i + 1))
  done
  pad=$target
  pose sit
}

wander() {
  local delta=$((RANDOM % 321 - 160))
  [ "$delta" -ge 0 ] && [ "$delta" -lt 50 ] && delta=50
  [ "$delta" -lt 0 ] && [ "$delta" -gt -50 ] && delta=-50
  # Turn around instead of walking into a wall
  [ $((pad + delta)) -gt "$high" ] && delta=$((-delta))
  [ $((pad + delta)) -lt "$low" ] && delta=$((-delta))
  walk_to $((pad + delta)) "$WALK_SPEED"
}

blink() {
  pose blink
  sleep 0.25
  pose sit
}

# Walks up to the island and plays with it. Only called on the display that
# has an island.
play_with_island() {
  local left=$((island - ISLAND_WIDTH / 2 - base)) right=$((island + ISLAND_WIDTH / 2 - base)) i wings
  # While a song plays the island is wider: its wings are the "music" item
  # (a title with quotes in it makes the query unreadable: then the wings are ignored)
  wings="$(sketchybar --query music 2>/dev/null | jq -r \
    'select(.geometry.drawing == "on") | .bounding_rects | to_entries[] | select(.value.origin[0] > -9000) | .value
     | "\(.origin[0] | floor) \(.origin[0] + .size[0] | floor)"' 2>/dev/null | head -1)"
  if [ -n "$wings" ]; then
    left=$((${wings% *} - base))
    right=$((${wings#* } - base))
  fi
  if [ $((pad + CAT_WIDTH / 2)) -lt $((island - base)) ]; then
    walk_to $((left - CAT_WIDTH + 2)) "$WALK_SPEED" # from the left, 2 points under the island
    facing=r
  else
    walk_to $((right - 2)) "$WALK_SPEED"
    facing=l
  fi
  i=0
  if [ $((RANDOM % 3)) -eq 0 ]; then
    # A few swats from where it sits
    while [ "$i" -lt 5 ]
    do
      pose paw
      sleep 0.25
      pose sit
      sleep 0.3
      i=$((i + 1))
    done
    return
  fi
  # Stands up on its hind legs, scratches at the island with both front paws,
  # then leans on it for a while
  while [ "$i" -lt 5 ]
  do
    pose stand1
    sleep 0.22
    pose stand2
    sleep 0.22
    i=$((i + 1))
  done
  pose lean
  sleep 2.5
  pose stand1
  sleep 0.3
  pose sit
}

# Rolls back, one leg up, and licks; halfway it freezes and stares, then goes on
groom() {
  local round i
  pose groom_stare
  sleep 0.5
  for round in 1 2
  do
    i=0
    while [ "$i" -lt 4 ]
    do
      pose groom1
      sleep 0.28
      pose groom2
      sleep 0.28
      i=$((i + 1))
    done
    pose groom_stare
    sleep 1
  done
  pose sit
}

# One breath of sleep: the Zs come out one by one and fade
snore() {
  pose sleep1
  sleep 0.7
  pose sleep2
  sleep 0.7
  pose sleep3
  sleep 0.9
  pose sleep0
}

fall_asleep() {
  mood=asleep
  pose sleep0
  sleep 1
  snore
}

jump() {
  sketchybar --animate sin 8 --set "$NAME" y_offset=$((floor + 9)) y_offset="$floor"
}

# Sets: battery  charge in percent; empty on a Mac without a battery
#       plugged  yes or no
power() {
  local info
  info="$(pmset -g batt)"
  battery="$(grep -Eo '[0-9]+%' <<< "$info" | head -1 | tr -d '%')"
  plugged=no
  grep -q 'AC Power' <<< "$info" && plugged=yes
}

battery_low() {
  power
  [ -n "$battery" ] && [ "$plugged" = no ] && [ "$battery" -lt "$LOW_BATTERY" ]
}

# Hungry: walks to the right end of its territory, the side the battery icon
# is on, and meows at it
beg() {
  local i=0
  walk_to "$high" "$WALK_SPEED"
  facing=r
  while [ "$i" -lt 4 ]
  do
    pose meow
    sleep 0.4
    pose sit
    sleep 0.3
    i=$((i + 1))
  done
}

# True while Music or Spotify is playing a song (plugins/music.sh keeps the file)
music_playing() {
  [ "$(head -1 "${TMPDIR:-/tmp}/sketchybar_music_state" 2>/dev/null)" = playing ]
}

# Bobs its head and swings its tail for a few bars
bop() {
  local i=0
  while [ "$i" -lt 6 ]
  do
    pose bop1
    sleep 0.3
    pose bop2
    sleep 0.3
    i=$((i + 1))
  done
  pose sit
}

# travel <display>: runs to the end of the bar on the side that display is on,
# leaps up and out, and drops into the other bar from the side it came from
travel() {
  local target=$1 here there side
  here="$(awk -v d="$display" '$1 == d { print $2 }' <<< "$displays")"
  there="$(awk -v d="$target" '$1 == d { print $2 }' <<< "$displays")"
  [ -z "$there" ] && return
  if [ "$there" -lt "${here:-0}" ]; then
    side=l
    walk_to "$low" "$RUN_SPEED"
  else
    side=r
    walk_to "$high" "$RUN_SPEED"
  fi
  facing=$side
  pose crouch1
  sleep 0.11
  pose crouch2
  sleep 0.11
  pose crouch1
  sleep 0.11
  pose leap
  sketchybar --animate sin 12 --set "$NAME" y_offset=$((floor + 45)) # up and out of the bar
  sleep 0.3

  # Still out of sight above the bar: change display and find the new edges
  sketchybar --set "$NAME" display="$target"
  local tries=5
  display=""
  while [ "$tries" -gt 0 ]
  do
    sleep 0.3
    measure && [ "$display" = "$target" ] && break
    tries=$((tries - 1))
  done
  if [ "$tries" -eq 0 ]; then
    # Could not find its place there: stand on the bar wherever it is
    sketchybar --set "$NAME" y_offset="$floor"
    pose sit
    return
  fi
  if [ "$side" = r ]; then pad=$low; else pad=$high; fi
  sketchybar --set "$NAME" padding_left="$pad"
  pose leap
  sketchybar --animate sin 12 --set "$NAME" y_offset="$floor"
  sleep 0.25
  pose sit
}

# Sets target: another display for the cat to visit, the one with the focus
# more often than not. Fails when there is nowhere else to go.
pick_display() {
  local focused others
  target=""
  [ "$(wc -l <<< "$displays")" -lt 2 ] && return 1
  focused="$(aerospace list-monitors --focused --format '%{monitor-appkit-nsscreen-screens-id}' 2>/dev/null)"
  if [ -n "$focused" ] && [ "$focused" != "$display" ]; then
    # The person is looking at another monitor: go there, most of the time
    [ $((RANDOM % 100)) -lt 30 ] && target=$focused
  elif [ $((RANDOM % 100)) -lt 4 ]; then
    # Bored of this one: wander off to any other
    others="$(awk -v d="$display" '$1 != d { print $1 }' <<< "$displays")"
    target="$(sed -n "$((RANDOM % $(wc -l <<< "$others") + 1))p" <<< "$others")"
  fi
  [ -n "$target" ]
}

run_away() {
  if [ "$pad" -lt $(((low + high) / 2)) ]; then
    walk_to $((pad + 220 + RANDOM % 160)) "$RUN_SPEED"
  else
    walk_to $((pad - 220 - RANDOM % 160)) "$RUN_SPEED"
  fi
}

# Sets px, py: where the mouse pointer is, in screen points from the top left
#      idle:   seconds since the last key press, click or mouse movement
pointer() {
  px=""
  py=""
  idle=""
  read -r px py idle <<< "$("$CAT_DIR/pointer" 2>/dev/null)"
  [ -z "$idle" ] && idle=0
  [ -n "$py" ]
}

# True while the pointer is in the bar or just below it, over the cat's territory
pointer_near() {
  pointer || return 1
  [ "$py" -ge $((top - 8)) ] && [ "$py" -le $((bottom + HUNT_BELOW)) ] &&
    [ "$px" -ge $((base + low - 40)) ] && [ "$px" -le $((base + high + CAT_WIDTH + 40)) ]
}

# pounce <padding>: crouches, wiggles, then leaps there and swats
pounce() {
  local target=$1 frames
  [ "$target" -gt "$high" ] && target=$high
  [ "$target" -lt "$low" ] && target=$low
  pose crouch1
  sleep 0.11
  pose crouch2
  sleep 0.11
  pose crouch1
  sleep 0.11
  pose crouch2
  sleep 0.11
  pose leap
  frames=14
  sketchybar --animate linear "$frames" --set "$NAME" padding_left="$target" \
             --animate sin $((frames / 2)) --set "$NAME" y_offset=$((floor + 8)) y_offset="$floor"
  sleep 0.27
  pad=$target
  pose paw
  sleep 0.16
  pose sit
  sleep 0.1
  pose paw
  sleep 0.16
  pose sit
}

# Goes after the pointer for as long as it stays close, up to HUNT_SECONDS
hunt() {
  local started=$SECONDS away=0 left right gap i
  bored_until=$(($(date +%s) + 15))
  while [ $((SECONDS - started)) -lt "$HUNT_SECONDS" ]
  do
    if ! pointer_near; then
      # Wait a moment in case it comes back
      away=$((away + 1))
      if [ "$away" -gt 6 ]; then
        bored_until=0
        break
      fi
      sleep 0.15
      continue
    fi
    away=0
    left=$((base + pad))
    right=$((left + CAT_WIDTH))

    if [ "$px" -ge "$left" ] && [ "$px" -le "$right" ]; then
      if [ "$py" -le "$bottom" ]; then
        # Got it: a flurry of swats, a jump, and away before it bites back
        i=0
        while [ "$i" -lt 3 ]
        do
          pose paw
          sleep 0.09
          pose sit
          sleep 0.07
          i=$((i + 1))
        done
        jump
        sleep 0.3
        run_away
        return
      fi
      # Right above the pointer, but it is below the bar, out of reach
      jump
      pose paw
      sleep 0.3
      pose sit
      sleep 0.5
      continue
    fi

    if [ "$px" -gt "$right" ]; then
      facing=r
      gap=$((px - right))
    else
      facing=l
      gap=$((left - px))
    fi

    if [ "$gap" -gt 140 ]; then
      # Too far to jump: trot closer, a stretch at a time so it can change course
      [ "$gap" -gt 220 ] && gap=220
      if [ "$facing" = r ]; then
        walk_to $((pad + gap - 90)) "$RUN_SPEED"
      else
        walk_to $((pad - gap + 90)) "$RUN_SPEED"
      fi
    elif [ "$facing" = r ]; then
      pounce $((px - base - CAT_WIDTH + 4)) # lands with its front paw on the pointer
    else
      pounce $((px - base - 4))
    fi
  done
  pose sit
}

case "$SENDER" in
  forced|display_change)
    # The bar was just loaded, or a monitor was plugged in or out: back on its
    # feet, and give the bars a moment to settle before measuring
    sketchybar --set "$NAME" y_offset="$floor"
    sleep 1
    ;;
esac

measure
case $? in
  0) ;;
  2) go_home; save; exit 0 ;;
  *) exit 0 ;;
esac

# Far outside its territory (a display changed size, or the bar's layout did):
# put it back inside
if [ "$pad" -lt $((low - 400)) ]; then
  pad=$((low + 20))
  sketchybar --set "$NAME" padding_left="$pad" y_offset="$floor"
elif [ "$pad" -gt $((high + 400)) ]; then
  pad=$((high - 20))
  sketchybar --set "$NAME" padding_left="$pad" y_offset="$floor"
fi

case "$SENDER" in
  forced|display_change)
    mood=awake
    facing=r
    pose sit
    ;;
  mouse.clicked)
    if [ "$mood" != awake ]; then
      mood=awake
      pose sit
      jump
    fi
    ;;
  mouse.entered|mouse.entered.global)
    # The pointer came into the bar
    [ "$mood" = awake ] && pointer_near && hunt
    ;;
  power_source_change)
    # The charger was just plugged in: food!
    power
    if [ "$mood" = awake ] && [ "$plugged" = yes ]; then
      jump
      sleep 0.35
      jump
      sleep 0.35
      pose meow
      sleep 0.4
      pose sit
    fi
    ;;
  front_app_switched)
    # The app name now covers the cat: get out from under it
    if [ "$pad" -lt "$low" ]; then
      mood=awake
      walk_to $((low + 20 + RANDOM % 60)) "$RUN_SPEED"
    fi
    ;;
  *)
    roll=$((RANDOM % 100))
    pointer
    if [ "$mood" = dozing ]; then
      if [ "$idle" -lt "$IDLE_SLEEP" ]; then
        # Somebody is back
        mood=awake
        pose sit
        jump
      elif [ "$idle" -lt "$IDLE_QUIET" ]; then
        snore
      fi
    elif [ "$idle" -ge "$IDLE_SLEEP" ]; then
      # Nobody around: sleep until they come back
      if [ "$mood" = awake ]; then
        pose sleep0
        sleep 1
      fi
      mood=dozing
      snore
    elif [ "$mood" = asleep ]; then
      if [ "$roll" -lt 12 ]; then
        mood=awake
        pose sit
      else
        snore
      fi
    elif [ "$(date +%s)" -ge "$bored_until" ] && pointer_near; then
      hunt
    elif pick_display; then
      travel "$target"
    elif [ "$roll" -lt 20 ] && battery_low; then
      beg
    elif [ "$roll" -ge 45 ] && music_playing; then
      bop
    elif [ "$roll" -lt 40 ]; then
      wander
    elif [ "$roll" -lt 55 ] && [ -n "$island" ]; then
      play_with_island
    elif [ "$roll" -lt 68 ]; then
      groom
    elif [ "$roll" -lt 90 ]; then
      blink
    else
      fall_asleep
    fi
    ;;
esac

save
