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

  # Wayfinder's agent team, run by crew (github.com/benj2468/crew): the five
  # authoring roles hourly and the footprint evaluator every four hours,
  # staggered so they rarely contend for the agents' one lock (a run that finds it taken skips to its next slot), the
  # principal's sweep nightly, and a poke every 3 minutes that starts a role's
  # unit as soon as Ben comments on one of its PRs. crew reads its config and
  # prompts from wayfinder's origin/main (.crew/crew.yaml). The state dir and
  # unit names are the ones run-loop.sh used, so its runs, lock and poke
  # debounce files carry over. The module turns on linger, which the units
  # and each session's memory cap need, and `Persistent` timers catch up a
  # slot missed while the VM slept with the Mac.
  services.crew = {
    enable = true;
    user = "bcape";
    projects.wayfinder = {
      root = "/home/bcape/sources/wayfinder";
      stateDir = "%h/.local/state/wayfinder-agents";
      worktrees = "/home/bcape/sources/wt-agent-{role}";
      unitPrefix = "wayfinder-agents-";
      authors = [ "ml" "security" "routing" "firmware" "hil" "footprint" ];
      schedule = {
        ml = "*-*-* *:00:00";
        security = "*-*-* *:20:00";
        routing = "*-*-* *:40:00";
        firmware = "*-*-* *:50:00";
        hil = "*-*-* *:30:00";
        footprint = "*-*-* 00/4:10:00";
        sweep = "*-*-* 23:30:00";
        poke = "*:0/3";
      };
    };
  };
}
