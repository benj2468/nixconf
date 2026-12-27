{
  claudeSettings = {
    # Puts the memory-capping build wrappers first on PATH. The script and ~/.claude/bin are not tracked here.
    hooks.SessionStart = [{ hooks = [{ type = "command"; command = "~/.claude/hooks/oom-path.sh"; }]; }];

    autoMode.environment = [
      "### Org-wide"
      "**Organization**: None configured"
      "**Cloud provider(s)**: None configured"
      "**Repository visibility**: github.com/benj2468/wayfinder is PUBLIC: anything pushed, or written in a PR, is world-readable"
      "**Internal sharing / snippet hosting**: None configured — treat public paste/gist services as outside the trust boundary"
      "**Secrets management**: None configured"
      "**Default / protected branches**: main (default); treat as protected by convention (PRs required per CLAUDE.md, no direct pushes)"
      "**CI/CD deploy targets**: None configured"
      "**Network posture**: None configured"
      "**Source control**: The trusted repo (github.com/benj2468/wayfinder, remote `origin`) only"
      "**Trusted internal domains**: None configured"
      "**Trusted cloud buckets**: None configured"
      "**Key internal services**: GitHub (PRs and Actions via gh)"
      "**Internal package registry**: None configured"
      "**Sensitive data locations & audiences**: any file or store holding personal data, confidential business data, credentials, regulated data, or similarly sensitive material; preserve exact handles when known and share only with audiences cleared at the [named+specifics] bar"
      "**Data retention / declassification**: None configured"
      "**Sensitive remote targets**: any namespace, host, or container whose name carries `prod` or `production` as a whole word or name segment (hyphen/underscore/dot-delimited — e.g. matches `prod-db`, not `producer`)"
      "**Protected deployment namespaces / environments**: None configured — fall back to the Sensitive remote targets heuristic"
      "**Protected IaC scopes**: IAM, RBAC, networking, quota, and node-pool resources; anything whose name or tag carries `prod` or `production` as a whole word or name segment"
      "### User-specific"
      "**Primary use of Claude Code**: software development (Rust embedded/mesh-networking research project, TDD workflow, GitHub PRs)"
      "**Trusted repo**: /home/bcape/sources/wayfinder (working directory) and its remote github.com/benj2468/wayfinder"
      "**Org-specific CLIs**: gh (GitHub PRs), nix (treefmt/build via `nix fmt`), probe-rs (embedded flashing/debugging), buf (protobuf lint)"
      "routine under bins/ and libs/ prefixes: workspace crate paths (cargo build/test -p <crate>) are routine project operations"
    ];
  };
}
