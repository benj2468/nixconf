# Takes this flake's inputs explicitly: flakes that import homeModules.default do not have them.
inputs: { config, lib, pkgs, ... }:
let
  official = lib.genAttrs [
    "pr-review-toolkit"
    "frontend-design"
    "skill-creator"
    "claude-code-setup"
    "claude-md-management"
    "hookify"
  ]
    (p: "${inputs.claude-plugins-official}/plugins/${p}");
  plugins = official // {
    inherit (inputs) ponytail chrome-devtools-mcp caveman andrej-karpathy-skills;
    context7 = "${inputs.context7}/plugins/claude/context7";
    # A plain skill, not a plugin, so it is /crew.
    crew = "${inputs.crew}/skills/crew";
  };

  runHook = command: { hooks = [{ type = "command"; inherit command; }]; };
  json = pkgs.formats.json { };
  settings = json.generate "claude-code-settings.json" config.claudeSettings;
in
{
  options.claudeSettings = lib.mkOption {
    inherit (json) type;
    default = { };
    description = "Claude Code settings, loaded on top of the host's own ~/.claude/settings.json.";
  };

  config = {
    # mkDefault, so home/hosts/<hostname>.nix or a flake importing homeModules.default can override; hooks append.
    claudeSettings = lib.mapAttrs (_: lib.mkDefault)
      {
        model = "claude-opus-5-5";
        theme = "dark";
        editorMode = "vim";
        awaySummaryEnabled = false;
        autoCompactEnabled = false;
        inputNeededNotifEnabled = true;
        agentPushNotifEnabled = true;
      } // {
      hooks = {
        UserPromptSubmit = [ (runHook "tmux-agent-state working") ];
        PostToolUse = [ (runHook "tmux-agent-state working") ];
        Notification = [ (runHook "tmux-agent-state waiting" // { matcher = "permission_prompt|elicitation_dialog"; }) ];
        Stop = [ (runHook "tmux-agent-state done") ];
        SessionEnd = [ (runHook "tmux-agent-state clear") ];
        PreToolUse = [ (runHook "rtk hook claude" // { matcher = "Bash"; }) ];
      };
      # The other plugins are linked below, as <name>@skills-dir.
      enabledPlugins."cc-plugin-you-should-know@builtin" = lib.mkDefault true;
      pluginConfigs."ponytail@skills-dir".options = {
        ledger = lib.mkDefault true;
        sendNames = lib.mkDefault false;
      };
    };

    # Not programs.claude-code.plugins: it links file by file, and Claude Code then
    # refuses ponytail's hooks ("Path escapes plugin directory").
    home.file = lib.mapAttrs' (name: source: lib.nameValuePair ".claude/skills/${name}" { inherit source; }) plugins;

    home.packages = [ pkgs.pyright pkgs.rust-analyzer ];

    programs.claude-code = {
      enable = true;

      # Not programs.claude-code.settings: that makes ~/.claude/settings.json read-only, and that file is the
      # host's (work login, /config, ...). Claude Code merges these on top of it.
      package = pkgs.symlinkJoin {
        inherit (pkgs.claude-code) pname version meta;
        paths = [ pkgs.claude-code ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        # Remote Control refuses to start with --settings.
        postBuild = ''
          wrapProgram $out/bin/claude --run 'case "''${1-}" in rc|remote-control) ;; *) set -- --settings ${settings} "$@" ;; esac'
        '';
      };

      # What pyright-lsp and rust-analyzer-lsp declare. Found on PATH, so a dev shell's own server wins.
      lspServers = {
        pyright = {
          command = "pyright-langserver";
          args = [ "--stdio" ];
          extensionToLanguage = { ".py" = "python"; ".pyi" = "python"; };
        };
        rust-analyzer = {
          command = "rust-analyzer";
          extensionToLanguage.".rs" = "rust";
        };
      };
    };
  };
}
