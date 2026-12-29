{
  config,
  pkgs,
  ...
}:
let
  ips = config.myModules.ips;
in
{
  imports = [ ../generic/modules ];
  networking = {
    hostName = "music";
    nameservers = [
      ips."pi.hole".ipv4.address
      ips."pi.hole".ipv6.address
      ips.cloudflare.ipv4.address
      ips.cloudflare.ipv6.address
    ];
    defaultGateway = ips.gateway.ipv4.address;
    interfaces.eth0.ipv4 = {
      addresses = [ ips.music.ipv4 ];
    };
  };
  system.stateVersion = "25.11";

  services.wyoming = {
    faster-whisper.servers."German" = {
      enable = true;
      language = "de";
      model = "medium-int8";
      beamSize = 3;
      uri = "tcp://0.0.0.0:10300";
    };
    openwakeword = {
      enable = true;
    };
    piper.servers."German" = {
      enable = true;
      voice = "de_DE-thorsten-medium";
      uri = "tcp://0.0.0.0:10200";
    };
  };

  services = {
    avahi = {
      enable = true;
      openFirewall = true;
      settings.reflector.enable-reflector = true;
    };
    music-assistant = {
      enable = true;
      #package = pkgs.unstable.music-assistant; # ToDo: Switch to unstable for better Updates but providers does not work with current unstable
      providers = [
        "audiobookshelf"
        "hass"
        "hass_players"
        "jellyfin"
        "radiobrowser"
        "sendspin"
        "snapcast"
        "theaudiodb"
      ];
    };
    snapserver = {
      enable = true;
      openFirewall = true;
      settings = {
        tcp-control.enabled = true;
        stream.source = [
          "librespot://${pkgs.librespot}/bin/librespot?name=Spotify&devicename=Snapcast&params=-z%2050000"
          "airplay://${pkgs.shairport-sync}/bin/shairport-sync?name=Airplay"
          "tcp://0.0.0.0:3333?name=Bluetooth%20Sesselzimmer&sampleformat=44100:16:2"
        ];
      };
    };
  };
  systemd.services.music-assistant.path = [ pkgs.snapcast ];

  networking.firewall = {
    allowedUDPPorts = [
      6001 # airplay
      6002
      6003
    ];
    allowedTCPPorts = [
      50000 # librespot
      50001 # librespot2
      5000 # airplay
      4444

      #Bluetooth
      3333

      # wyoming
      10200
      10300
      10400

      # music-assistant
      8095
      8097
    ];
  };

}
