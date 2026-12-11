{ config, pkgs, ... }:
let
  grpc = config.services.hydra.queueRunner.grpc;
in
{
  nix.settings.allowed-uris = [
    "github:"
    "gitlab:"
    "git+https://github.com/"
    "git+ssh://github.com/"
  ];
  services.hydra = {
    enable = true;
    #package = hydra;
    smtpHost = "localhost";
    useSubstitutes = true;
    hydraURL = "https://hydra.honermann.info";
    notificationSender = "hydra@honermann.info";
    evaluatorSettings.evaluator_max_memory_size = 6144;
  };

  services.hydra-builder = {
    enable = true;
    queueRunnerAddr = "http://${grpc.address}:${toString grpc.port}";
  };

  networking.firewall.allowedTCPPorts = [ config.services.hydra.port ];

  nix.buildMachines = [
    {
      hostName = "localhost";
      protocol = null;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      supportedFeatures = [
        "kvm"
        "nixos-test"
        "big-parallel"
        "benchmark"
      ];
      maxJobs = 8;
    }
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  sops.secrets = {
    binarySigKey.sopsFile = ../secrets/r-desktop/hydra.yaml;
    git-credentials = {
      group = config.users.groups.keys.name;
      mode = "0440";
    };
  };

  services.nix-serve = {
    enable = true;
    openFirewall = true;
    secretKeyFile = config.sops.secrets.binarySigKey.path;
    package = pkgs.nix-serve-ng;
  };

  myModules.folder.folders = {
    "/var/lib/postgresql" = { };
    "/var/lib/hydra".backup = false;
  };
  users.users.hydra.extraGroups = [ "keys" ];
  programs.git = {
    enable = true;
    config.credential."https://github.com/RaHoni/".helper =
      "store --file=${config.sops.secrets.git-credentials.path}";
  };
}
