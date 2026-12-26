# Takes this flake's inputs explicitly: flakes that import homeModules.default do not have them.
inputs: { lib, pkgs, ... }:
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
in
{
  # Not programs.claude-code.plugins: it links file by file, and Claude Code then
  # refuses ponytail's hooks ("Path escapes plugin directory").
  home.file = lib.mapAttrs' (name: source: lib.nameValuePair ".claude/skills/${name}" { inherit source; }) plugins;

  home.packages = [ pkgs.pyright pkgs.rust-analyzer ];

  # `settings` and `marketplaces` stay unset: either one makes ~/.claude/settings.json read-only.
  programs.claude-code = {
    enable = true;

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
}
