{ pkgs, ... }:
{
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
      wayfinder-agents-ml = agent "ml"; # alias for `work ml`, valid before and after the roles refactor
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
      wayfinder-agents-ml = at "*-*-* *:00:00";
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
}
