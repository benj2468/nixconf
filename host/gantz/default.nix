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
      wayfinder-agents-ml = agent "ml";
      wayfinder-agents-sweep = agent "sweep";
    };
  systemd.user.timers = {
    wayfinder-agents-ml = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "hourly";
        Persistent = true;
      };
    };
    wayfinder-agents-sweep = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* 23:30:00";
        Persistent = true;
      };
    };
  };
}
