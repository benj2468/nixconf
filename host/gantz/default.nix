{ pkgs, inputs, ... }:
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

  # Wayfinder's agent team (wayfinder/scripts/agents/README.md). The script
  # re-execs the origin/main copy of itself, so this only has to locate a
  # checkout. Linger gives these user units, and the run's
  # `systemd-run --user --scope` memory cap, a user manager with nobody
  # logged in. `Persistent` runs a slot that was missed while the VM slept
  # with the Mac, once the VM wakes.
  users.users.bcape.linger = true;
  systemd.user.services =
    let
      agent = cmd: {
        description = "wayfinder agents: run-loop.sh ${cmd}";
        unitConfig.ConditionUser = "bcape";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.bash}/bin/bash %h/sources/wayfinder/scripts/agents/run-loop.sh ${cmd}";
          # Each claude run has its own 90 min timeout; a review loop can
          # chain several of them.
          TimeoutStartSec = "8h";
        };
      };
    in
    {
      # ml runs on crew (services.crew below).
      wayfinder-agents-security = agent "work security";
      wayfinder-agents-routing = agent "work routing";
      wayfinder-agents-firmware = agent "work firmware";
      wayfinder-agents-sweep = agent "sweep";
      # Reads GitHub only (no claude session) and starts a role's unit above
      # as soon as Ben comments on one of its PRs, instead of at its slot.
      wayfinder-agents-poke = agent "poke" // {
        serviceConfig = (agent "poke").serviceConfig // { TimeoutStartSec = "5min"; };
      };
    };
  # Authoring roles hourly, staggered so they rarely contend for the agents'
  # shared lock (a run that finds it taken skips to its next slot).
  systemd.user.timers =
    let
      at = calendar: {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = calendar;
          Persistent = true;
        };
      };
    in
    {
      wayfinder-agents-security = at "*-*-* *:20:00";
      wayfinder-agents-routing = at "*-*-* *:40:00";
      wayfinder-agents-firmware = at "*-*-* *:50:00";
      wayfinder-agents-sweep = at "*-*-* 23:30:00";
      # Not Persistent: a missed poke needs no catch-up, the next one sees
      # the same comments.
      wayfinder-agents-poke = {
        wantedBy = [ "timers.target" ];
        timerConfig.OnCalendar = "*:0/3";
      };
    };

  # The same team, moving to crew (github.com/benj2468/crew) one role at a
  # time. crew shares run-loop.sh's state dir (so the same lock, runs and poke
  # debounce files) and worktrees, and its units keep the old names, so the
  # bash poke above still starts a moved role. To move another role, delete it
  # from both attrsets above and add it to `schedule` here.
  services.crew = {
    enable = true;
    user = "bcape";
    projects.wayfinder = {
      root = "/home/bcape/sources/wayfinder";
      stateDir = "%h/.local/state/wayfinder-agents";
      worktrees = "/home/bcape/sources/wt-agent-{role}";
      unitPrefix = "wayfinder-agents-";
      authors = [ "ml" "security" "routing" "firmware" ];
      schedule.ml = "*-*-* *:00:00";
    };
  };
}
