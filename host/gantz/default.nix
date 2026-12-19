{ inputs, ... }:
{
  imports = [ inputs.crew.nixosModules.default ];

  haganah = {
    enable = true;
    users.enable = true;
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
  services.crew = {
    enable = true;
    user = "bcape";
    projects.wayfinder = {
      repo = "benj2468/wayfinder";
      stateDir = "~/.local/state/wayfinder-agents";
      unitPrefix = "wayfinder-agents-";
    };
    # The dashboard, every project above under /p/<name>/, as its own unit
    # (crew-dashboard). It has no login, so it stays on loopback: reach it with
    # `ssh -N -L 4177:127.0.0.1:4177 gantz`, then http://localhost:4177/.
    serveDashboard = true;
    socketAddr = "127.0.0.1:4177";
  };
}
