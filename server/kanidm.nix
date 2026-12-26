{
  config,
  pkgs,
  sops,
  ...
}:
let
  secrets = config.sops.secrets;
  inherit (pkgs) fetchurl fetchzip;
  logos = {
    audiobookshelf = ./audiobookshelf.svg;
    headscale = fetchurl {
      url = "https://github.com/juanfont/headscale/raw/refs/heads/main/docs/assets/logo/headscale3_header_stacked_left.svg";
      hash = "sha256-1W+e1cQXKb9izpmKws9OeX9NwoSHwCON/aoYzNbYU2w=";
    };
    homeassistant = "${
      fetchzip {
        url = "https://github.com/home-assistant/assets/raw/refs/heads/master/logo/home-assistant-logo.zip";
        stripRoot = false;
        hash = "sha256-RyHOMs2mniPCclhJoRtrEexzJqBYtRT3lmvSRBB7AFI=";
      }
    }/home-assistant-logomark-color-on-light.svg";
    jellyfin = fetchurl {
      url = "https://raw.githubusercontent.com/jellyfin/jellyfin-ux/refs/heads/master/logos/SVG/jellyfin-icon--color-on-dark.svg";
      hash = "sha256-zzJisO7mpHuKCVFe8B3ZohUctYAiZF5orL8J78nQ7SA=";
    };
    jellyseerr = fetchurl {
      url = "https://raw.githubusercontent.com/seerr-team/seerr/refs/heads/develop/public/logo_stacked.svg";
      hash = "sha256-z02uPZnGLc/QDyi3zsgO6H2UajFrfxe7Lsy1Hs8BGbM=";
    };
    nextcloud = fetchurl {
      url = "https://nextcloud.com/c/uploads/2025/10/Nextcloud_01-standard-logo.svg";
      hash = "sha256-hbruWtEIgxGRgdbWFT877SiAIPablfyxMWvke06EgGs=";
    };
  };
in
{
  imports = [
    sops
    ../generic/modules
  ];
  networking = {
    hostName = "kanidm";
    defaultGateway.address = config.myModules.ips.gateway.ipv4.address;
    interfaces.eth0 = {
      ipv4.addresses = [
        config.myModules.ips.kanidm.ipv4
      ];
    };
  };

  nix.settings.extra-experimental-features = [
    "nix-command"
    "flakes"

  ];

  sops = {
    defaultSopsFile = ../secrets/server/kanidm.yaml;
    age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      generateKey = true; # generate key above if it does not exist yet (has to be added manually to .sops.yaml)
      sshKeyPaths = [ ];
    };
    secrets = {
      admin_password.owner = "kanidm";
      idm_admin_password.owner = "kanidm";
      nextcloud_service.owner = "kanidm";
      audiobookshelf_service.owner = "kanidm";
      headscale = {
        owner = "kanidm";
        sopsFile = ../secrets/headscale.yaml;
      };
      jellyfin_service.owner = "kanidm";
      jellyseerr_service.owner = "kanidm";
    };
  };

  users.users.kanidm = {
    uid = 999;
  };

  environment.systemPackages = [ config.services.kanidm.package ];

  services.kanidm = {
    package = pkgs.kanidmWithSecretProvisioning_1_12;
    server = {
      enable = true;
      settings = {
        bindaddress = "0.0.0.0:443";
        ldapbindaddress = "0.0.0.0:3636";
        http_client_address_info.x-forward-for = [
          config.myModules.ips.ssl-proxy.ipv4.address
        ];
        version = "2";
        domain = "account.honermann.info";
        origin = "https://account.honermann.info";
        tls_key = "/var/lib/acme/account.honermann.info/key.pem";
        tls_chain = "/var/lib/acme/account.honermann.info/fullchain.pem";
      };
    };
    provision = {
      enable = true;
      adminPasswordFile = secrets.admin_password.path;
      idmAdminPasswordFile = secrets.idm_admin_password.path;

      groups = {
        mail-server = { };
        jellyfin = { };
        jellyfin-admin = { };
        jellyseerr = { };
        jellyseerr-admin = { };
        nextcloud = { };
        hass-admin = { };
        hass = { };
        headscale = { };
        family = { };
        messdiener = { };
        streaming = { };
        ferienfreizeit = { };
        nextcloud_admin = { };
        audiobookshelf = { };
        audiobookshelf_admin = { };
      };

      systems.oauth2 = {
        audiobookshelf_service = {
          displayName = "Audiobookshelf";
          imageFile = logos.audiobookshelf;
          originLanding = "https://hoerbuecher.honermann.info/audiobookshelf/auth/openid?callback=https://hoerbuecher.honermann.info/audiobookshelf/login/";
          originUrl = [
            "https://hoerbuecher.honermann.info/auth/openid/callback"
            "https://hoerbuecher.honermann.info/auth/openid/mobile-redirect"
          ];
          basicSecretFile = secrets.audiobookshelf_service.path;
          scopeMaps.audiobookshelf = [
            "openid"
            "profile"
            "email"
          ];
        };
        headscale_service = {
          displayName = "Headscale";
          imageFile = logos.headscale;
          originLanding = "https://headscale.honermann.info/oidc/callback";
          originUrl = [ "https://headscale.honermann.info/oidc/callback" ];
          basicSecretFile = secrets.headscale.path;
          scopeMaps.headscale = [
            "openid"
            "profile"
            "email"
          ];
        };
        nextcloud_service = {
          displayName = "Nextcloud main instance";
          imageFile = logos.nextcloud;
          originLanding = "https://honermann.info/apps/user_oidc/login/1";
          originUrl = [
            "https://honermann.info/apps/user_oidc/code"
            "https://nextcloud.honermann.info/apps/user_oidc/code"
          ];
          basicSecretFile = secrets.nextcloud_service.path;
          scopeMaps.nextcloud = [
            "openid"
            "profile"
            "email"
          ];
          claimMaps.groups.valuesByGroup = {
            family = [ "Familie" ];
            messdiener = [ "Messdiener" ];
            ferienfreizeit = [ "Ferienfreizeit" ];
            streaming = [ "Streaming" ];
            nextcloud_admin = [ "admin" ];
          };

        };
        homeassistant_service = {
          displayName = "Home Assistant";
          imageFile = logos.homeassistant;
          originLanding = "https://home.honermann.info/auth/oidc/redirect";
          originUrl = "https://home.honermann.info/auth/oidc/callback";
          public = true;
          scopeMaps.hass = [
            "openid"
            "profile"
            "email"
            "groups"
          ];
        };
        jellyfin_service = {
          displayName = "Jellyfin";
          imageFile = logos.jellyfin;
          originLanding = "https://media.honermann.info/sso/OID/start/kanidm";
          preferShortUsername = true;
          originUrl = [
            "https://media.honermann.info/sso/OID/redirect/kanidm"
            "https://media.honermann.info/sso/OID/r/kanidm"
          ];
          basicSecretFile = secrets.jellyfin_service.path;
          scopeMaps.jellyfin = [
            "openid"
            "profile"
            "email"
            "groups"
          ];
        };
        jellyseerr_service = {
          displayName = "Jellyseerr";
          imageFile = logos.jellyseerr;
          originLanding = "https://anfragen.honermann.info/login";
          preferShortUsername = true;
          originUrl = [
            "https://anfragen.honermann.info/profile/settings/linked-accounts"
          ];
          basicSecretFile = secrets.jellyseerr_service.path;
          scopeMaps.jellyseerr = [
            "openid"
            "profile"
            "email"
            "groups"
          ];
        };
      };

      persons = {
        raoul = {
          displayName = "Raoul";
          legalName = "Raoul Honermann";
          mailAddresses = [ "raoul@honermann.info" ];
          groups = [
            "family"
            "nextcloud"
            "nextcloud_admin"
            "jellyfin"
            "jellyfin-admin"
            "jellyseerr"
            "jellyseerr-admin"
            "hass"
            "hass-admin"
            "headscale"

            "messdiener"
            "streaming"
            "ferienfreizeit"
            "audiobookshelf"
            "audiobookshelf_admin"
          ];
        };
        christoph = {
          displayName = "C.Honi";
          legalName = "Christoph Honermann";
          mailAddresses = [
            "christoph@honermann.info"
            "christoph.honermann@web.de"
          ];
          groups = [
            "family"
            "nextcloud"
            "audiobookshelf"
            "headscale"
            "hass"
            "hass-admin"
          ];
        };
        sylvia = {
          displayName = "Sylvia";
          legalName = "Sylvia Honermann";
          mailAddresses = [
            "sylvia@honermann.info"
            "sylvia.honermann@web.de"
          ];
          groups = [
            "family"
            "nextcloud"
            "audiobookshelf"
            "headscale"
            "hass"
          ];
        };
        stella = {
          displayName = "Stella";
          legalName = "Stella Honermann";
          mailAddresses = [ "stella.honermann@web.de" ];
          groups = [
            "family"
            "nextcloud"
            "audiobookshelf"
            "headscale"
            "hass"

            "messdiener"
          ];
        };
        jasmine = {
          displayName = "Jasmine";
          legalName = "Jasmine Weyck";
          mailAddresses = [ "jasmine.weyck@web.de" ];
          groups = [
            "nextcloud"
            "audiobookshelf"
            "headscale"
            "jellyfin"
          ];
        };
        maximilian = {
          displayName = "maximilian";
          legalName = "Maximilian Inckmann";
          mailAddresses = [ "maximilian@inckmann.de" ];
          groups = [
            "nextcloud"
            "audiobookshelf"
            "headscale"
            "jellyfin"
            "jellyseerr"
          ];
        };
      };
    };
  };
  networking.firewall.allowedTCPPorts = [
    443
    3636
  ];
  system.stateVersion = "25.05";
}
