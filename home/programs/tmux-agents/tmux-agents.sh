#!/usr/bin/env bash
# Navigate tmux windows running Claude Code agents (state set by tmux-agent-state).
#   tmux-agents pick     fzf dashboard of every agent, most urgent first, with live pane preview
#   tmux-agents next     jump to the agent that has waited longest (falls back to oldest finished)
#   tmux-agents summary  "▲2 ●1 ◐3" counts for the status bar
#   tmux-agents list     raw list: target<TAB>state<TAB>age<TAB>name
now=$(date +%s)

# Urgency order: waiting > done > working > idle; oldest first within a state.
list() {
  tmux list-windows -a -F '#{@agent_state}	#{@agent_since}	#{session_name}:#{window_index}	#{window_name}' |
    awk -F'\t' -v now="$now" '$1 != "" {
      p = ($1 == "waiting") ? 0 : ($1 == "done") ? 1 : ($1 == "working") ? 2 : 3
      age = now - $2
      a = (age < 60) ? age "s" : (age < 3600) ? int(age / 60) "m" : int(age / 3600) "h"
      printf "%d\t%012d\t%s\t%s\t%s\t%s\n", p, $2, $3, $1, a, $4
    }' |
    sort -t $'\t' -k1,1n -k2,2n |
    cut -f3-
}

case ${1:-pick} in
  list) list ;;

  summary)
    list | awk -F'\t' '{ c[$2]++ } END {
      s = ""
      if (c["waiting"]) s = s "#[fg=#f38ba8,bold]▲" c["waiting"] " "
      if (c["done"])    s = s "#[fg=#a6e3a1,bold]●" c["done"] " "
      if (c["working"]) s = s "#[fg=#f9e2af,nobold]◐" c["working"] " "
      if (s != "") print s "#[default]"
    }'
    ;;

  next)
    target=$(list | awk -F'\t' '$2 == "waiting" || $2 == "done" { print $1; exit }')
    if [[ -n $target ]]; then
      tmux switch-client -t "$target"
    else
      tmux display-message "no agent needs you ✓"
    fi
    ;;

  pick)
    selection=$(
      list | awk -F'\t' '{
        icon = ($2 == "waiting") ? "\033[31m▲ needs you" : ($2 == "done") ? "\033[32m● done     " : ($2 == "working") ? "\033[33m◐ working  " : "\033[90m· idle     "
        printf "%s\t%s\033[0m  %-5s %-12s %s\n", $1, icon, $3, $1, $4
      }' |
        fzf --ansi --reverse --no-sort --delimiter='\t' --with-nth=2 \
          --header='enter: jump   ctrl-x: kill window' \
          --preview='tmux capture-pane -ep -t {1} | grep -v "^[[:space:]]*$" | tail -n 60' \
          --preview-window='right,60%,border-left,follow' \
          --bind='ctrl-x:execute-silent(tmux kill-window -t {1})+abort'
    ) || exit 0
    tmux switch-client -t "$(cut -f1 <<<"$selection")"
    ;;

  *)
    echo "usage: tmux-agents [pick|next|summary|list]" >&2
    exit 2
    ;;
esac
