{ pkgs, ... }:
let
  # Keybindings mirror tmux.nix. herdr defaults that collide with the tmux keys move to
  # alt/shift variants.
  keys = {
    prefix = "ctrl+a";

    # prefix+? lists every binding. prefix+q detaches and leaves the panes running;
    # `herdr server stop` kills them.
    help = "prefix+?";
    detach = "prefix+q";

    # prefix+r reloads config (tmux); herdr resize mode moves to prefix+alt+r.
    reload_config = "prefix+r";
    resize_mode = "prefix+alt+r";

    # | and \ split side by side, - and _ stack.
    split_vertical = [ "prefix+|" "prefix+\\" "prefix+v" ];
    split_horizontal = [ "prefix+minus" "prefix+_" ];

    # Focus on h/j/k/l is the herdr default. H/J/K/L resize (tmux); swap moves to alt.
    resize_pane_left = "prefix+shift+h";
    resize_pane_down = "prefix+shift+j";
    resize_pane_up = "prefix+shift+k";
    resize_pane_right = "prefix+shift+l";
    swap_pane_left = "prefix+alt+h";
    swap_pane_down = "prefix+alt+j";
    swap_pane_up = "prefix+alt+k";
    swap_pane_right = "prefix+alt+l";

    # herdr tabs are tmux windows: ctrl+h/ctrl+l step through them, Tab jumps back.
    previous_tab = [ "prefix+ctrl+h" "prefix+p" ];
    next_tab = [ "prefix+ctrl+l" "prefix+n" ];
    last_pane = "prefix+tab";
    cycle_pane_next = "prefix+alt+o";
    cycle_pane_previous = "prefix+shift+tab";

    copy_mode = [ "prefix+enter" "prefix+[" ];

    # prefix+s is the session navigator (tmux fzf switcher); prefix+g is lazygit.
    goto = "prefix+s";
    settings = "prefix+shift+s";
    open_notification_target = "prefix+shift+o";

    command = [
      {
        key = "prefix+g";
        type = "popup";
        command = ''cd "$HERDR_ACTIVE_PANE_CWD" && exec lazygit'';
        description = "lazygit";
        width = "90%";
        height = "90%";
      }
      {
        key = "prefix+o";
        type = "popup";
        command = ''cd "$HERDR_ACTIVE_PANE_CWD" && exec "''${SHELL:-sh}"'';
        description = "scratch shell";
        width = "80%";
        height = "75%";
      }
    ];
  };

  # Copies the calling pane's terminal title (OSC 0/2) to its herdr tab label.
  # - Run from a Claude Code hook: Claude Code writes the conversation topic as the title.
  # - Only overwrites a default (all-digit) label or a label this script set before, so
  #   manual renames (prefix+shift+t) stick.
  tabTitle = pkgs.writeShellApplication {
    name = "herdr-tab-title";
    runtimeInputs = [ pkgs.jq pkgs.coreutils ];
    text = ''
      [[ -n ''${HERDR_PANE_ID:-} && -n ''${HERDR_TAB_ID:-} ]] || exit 0
      herdr=''${HERDR_BIN_PATH:-herdr}

      title=$("$herdr" pane get "$HERDR_PANE_ID" | jq -r '.result.pane.terminal_title_stripped // empty')
      [[ -n $title ]] || exit 0

      tab=$("$herdr" tab get "$HERDR_TAB_ID")
      label=$(jq -r '.result.tab.label' <<<"$tab")
      [[ $label == "$title" ]] && exit 0

      state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/herdr-tab-title"
      state_file="$state_dir/''${HERDR_TAB_ID//[^A-Za-z0-9_-]/_}"
      last_auto_label=$(cat "$state_file" 2>/dev/null || true)
      # herdr's default label is an all-digit creation index.
      [[ $label =~ ^[0-9]+$ || $label == "$last_auto_label" ]] || exit 0

      "$herdr" tab rename "$HERDR_TAB_ID" "$title" >/dev/null
      mkdir -p "$state_dir"
      printf '%s' "$title" >"$state_file"
    '';
  };
in
{
  home.packages = [ tabTitle ];

  programs.herdr = {
    enable = true;
    settings = {
      onboarding = false;
      inherit keys;

      theme.name = "catppuccin";

      ui = {
        # Frame every pane, including a lone one, and name agent panes on their border.
        pane_borders = "always";
        pane_outer_borders = true;
        show_agent_labels_on_pane_borders = true;
        # catppuccin mocha blue rather than the default cyan.
        accent = "#89b4fa";
        status_indicators = "symbols";
      };
    };
  };

  # Replaces the writable copy an earlier version of this module kept here.
  xdg.configFile."herdr/config.toml".force = true;
}
