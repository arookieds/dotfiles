#!/usr/bin/env bash

# Highlights the rift workspace that has focus. Runs on the rift_workspace_changed event,
# which rift sends on workspace and focus changes (run_on_start in ~/.config/rift/config.toml).

focused=$(/opt/homebrew/bin/rift-cli query workspaces 2>/dev/null |
  /usr/bin/jq -r '.[] | select(.is_focused) | .name')

# rift not answering (not started yet): leave the bar as it is.
[ -z "$focused" ] && exit 0

args=()
for sid in $(seq 1 12); do
  if [ "$sid" = "$focused" ]; then
    args+=(--set "space.$sid" background.drawing=on)
  else
    args+=(--set "space.$sid" background.drawing=off)
  fi
done
sketchybar "${args[@]}"
