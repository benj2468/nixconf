{ inputs, config, ... }:
{
  imports = [ inputs.crew.nixosModules.default ];

  haganah = {
    enable = true;
    users.enable = true;
    useRemoteBuilder = true;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Cross compilation support
  boot.binfmt.emulatedSystems = [ "x86_64-linux" ];

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Wayfinder's agent team, run by crew (github.com/benj2468/crew) as one
  # `crew service` user unit. Who is on the team and when each role runs is
  # wayfinder's business, not this host's: the service reads both from
  # .crew/crew.yaml (`schedule:`) at origin/main, re-fetched every few minutes,
  # so a schedule change (the hardware freeze, a new role) is a wayfinder PR,
  # not a rebuild here.
  #
  # The service owns its own clone of wayfinder, in the state dir, and adds
  # the roles' worktrees to that clone, never to ~/sources/wayfinder. The state
  # dir and unit prefix are the ones the timers (and run-loop.sh before them)
  # used, so runs, the lock, poke's debounce files and the shared build cache
  # carry over, and each run is still `wayfinder-agents-<role>.service` in
  # journalctl. The module turns on linger, which the service and each
  # session's memory cap need. A slot missed while the VM slept with the Mac
  # runs once on waking.
  #
  # The team runs as its own user, crew: not in wheel, docker or nix's
  # trusted-users, so an agent session cannot become root or reach bcape's
  # files. That is what lets wheel (bcape) sudo without a password below.
  # crew has its own Claude login, its own copy of the GitHub App key
  # (~crew/.config/crew/apps) and the state dir under ~crew.
  users.groups.crew = { };
  users.users.crew = {
    isNormalUser = true;
    group = "crew";
    description = "crew agent teams";
  };
  security.sudo.wheelNeedsPassword = false;

  services.crew = {
    enable = true;
    user = "crew";
    # The plugins bcape uses, less the ones that do not suit an unattended
    # session: chrome-devtools (an MCP server, which crew never loads), the LSPs
    # (rust-analyzer alone can take the whole 4.5 GB session cap), and rtk (its
    # hook carries commands past the agents' deny list).
    claudePlugins = [ "${inputs.ponytail}" ] ++ map (p: "${inputs.claude-plugins-official}/plugins/${p}") [
      "pr-review-toolkit"
      "frontend-design"
      "skill-creator"
      "claude-code-setup"
    ];
    projects.wayfinder = {
      repo = "benj2468/wayfinder";
      stateDir = "~/.local/state/wayfinder-agents";
      unitPrefix = "wayfinder-agents-";
    };
    projects.crew = {
      repo = "benj2468/crew";
      stateDir = "~/.local/state/crew-agents";
      unitPrefix = "crew-agents-";
    };
    # The dashboard, every project above under /p/<name>/, as its own unit
    # (crew-dashboard). It has no login, so it listens on loopback only, and
    # tailscale serve (below) puts it on the tailnet over HTTPS. allowedHosts
    # is the name tailscale serve sends as Host; any other is refused.
    serveDashboard = true;
    socketAddr = "127.0.0.1:4177";
    allowedHosts = [ "gantz.tail551489.ts.net" ];
  };

  # https://gantz.tail551489.ts.net:4177/ -> crew's dashboard. Tailnet only, a
  # real certificate, nothing opened in the firewall. tailscaled keeps its
  # serve config itself; this unit only writes it down here. Other services
  # get their own --https=<port> the same way, leaving 443 free.
  systemd.services.tailscale-serve-crew = {
    description = "tailscale serve: crew's dashboard on :4177";
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${config.services.tailscale.package}/bin/tailscale serve --bg --https=4177 http://127.0.0.1:4177";
      # tailscaled can be up before it is logged in.
      Restart = "on-failure";
      RestartSec = "15s";
    };
  };
}
