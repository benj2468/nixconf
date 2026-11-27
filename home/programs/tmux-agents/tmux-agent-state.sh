#!/usr/bin/env bash
# Claude Code hook -> tmux window state, read by the status bar and tmux-agents.
#   usage: tmux-agent-state working|waiting|done|clear   (hook JSON on stdin is ignored)
# Sets window options on the calling pane's window:
#   @agent_state  working | waiting | done | idle
#   @agent_since  epoch seconds the current state began
cat >/dev/null 2>&1 || true
[[ -n ${TMUX_PANE:-} ]] || exit 0

state=$1
pane=$TMUX_PANE

if [[ $state == clear ]]; then
  tmux set -wu -t "$pane" @agent_state \; set -wu -t "$pane" @agent_since
  exit 0
fi

# Finishing while you are already looking at the window: nothing to flag.
if [[ $state == "done" && $(tmux display -p -t "$pane" '#{&&:#{window_active},#{session_attached}}') == 1 ]]; then
  state=idle
fi

# Same state as before: keep the original timestamp (PostToolUse fires a lot).
[[ $(tmux display -p -t "$pane" '#{@agent_state}') == "$state" ]] && exit 0

tmux set -w -t "$pane" @agent_state "$state" \; set -w -t "$pane" @agent_since "$(date +%s)"
tmux refresh-client -S 2>/dev/null || true # redraw now rather than at the next status-interval
