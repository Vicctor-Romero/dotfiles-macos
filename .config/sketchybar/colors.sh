#!/bin/bash

# Tokyo Night (Night) palette, the same theme the terminal uses.
# The bar is a solid strip in the terminal's background color; the color lives
# in the icons and in the block of the focused workspace.
export BLUE=0xff7aa2f7
export MAGENTA=0xffbb9af7
export CYAN=0xff7dcfff
export GREEN=0xff9ece6a
export YELLOW=0xffe0af68
export ORANGE=0xffff9e64
export RED=0xfff7768e
export TRANSPARENT=0x00000000

export BAR_COLOR=0xff1a1b26       # the terminal background
export SEPARATOR_COLOR=0xff292e42 # thin lines between groups, popup border
export TRACK_COLOR=0x40c0caf5     # slider track

export WHITE=0xffc0caf5 # the terminal foreground: regular text
export GREY=0xffa9b1d6  # less important text
export INK=0xff1a1b26   # text on top of the focused workspace's colored block

export ICON_COLOR=$WHITE # Color of all icons
export LABEL_COLOR=$WHITE # Color of all labels
export POPUP_BACKGROUND_COLOR=$BAR_COLOR
export POPUP_BORDER_COLOR=$SEPARATOR_COLOR
