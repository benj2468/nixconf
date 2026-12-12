{ pkgs, lib, config, ... }:
let cfg = config.haganah.router; in
{
  options.haganah.router = {
    enable = lib.mkEnableOption "Enable the Router module";

    bridgeName = lib.mkOption {
      type = lib.types.str;
      default = "br0";
    };

    openFirewall = lib.mkEnableOption "Open the firewall for Router" // { default = true; };

    bridgeInterfaces = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "enp4s0" ];
    };
  };


  config = lib.mkIf cfg.enable {

    assertions = [
      {
        assertion = config.networking.useNetworkd;
        message = ''
          Router configurations should use static network configurations using networkd.
        '';
      }
    ];

    environment.systemPackages = with pkgs; [
      tcpdump
    ];

    networking.interfaces."${cfg.bridgeName}".ipv4.addresses = [
      {
        address = "10.101.101.1";
        prefixLength = 24;
      }
    ];

    networking.bridges."${cfg.bridgeName}" = {
      interfaces = cfg.bridgeInterfaces;
    };

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedUDPPorts = [ 67 68 ];
    };

    networking.nat = {
      enable = true;
      internalIPs = [ "10.101.101.0/24" ];
      internalInterfaces = [ cfg.bridgeName ];
    };

    # DHCP for the bridge, plus DNS for the tailnet's haganah.net split
    # route (answered from networking.hosts). The host's own resolver is
    # systemd-resolved (haganah.nix), so dnsmasq stays out of resolv.conf,
    # binds only its own interfaces (resolved's stub holds 127.0.0.53:53,
    # and tailscale0 comes up after dnsmasq), and forwards the rest to
    # resolved instead of reading an openresolv-generated upstream file.
    services.dnsmasq = {
      enable = true;
      resolveLocalQueries = false;
      settings = {
        bind-dynamic = true;
        no-resolv = true;
        server = [ "127.0.0.53" ];
        interface = [ cfg.bridgeName "tailscale0" ];
        dhcp-option = [
          "option:router,10.101.101.1"
          "option:dns-server,100.100.100.100"
        ];
        no-dhcp-interface = "tailscale0";
        dhcp-range = [ "10.101.101.100,10.101.101.200,12h" ];
      };
    };
  };
}
