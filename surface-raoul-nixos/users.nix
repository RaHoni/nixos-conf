{ pkgs, self, ... }:

{
  users.users = rec {
    raoul = {
      enable = false;
      isNormalUser = true;
      description = "Raoul Honermann";
      hashedPassword = "$y$j9T$2qmWuo6/DJXoG.45LLjDX/$Y/NnNHfsQXULwubyI1lPavjfe3fYv/KTWMR4aPLhsSB";
      extraGroups = [
        "networkmanager"
        "wheel"
        "i2c"
      ];
      packages = with pkgs; [
        ddcutil
        discord
        gh
        maliit-keyboard
        #rnix-lsp
        texliveFull
        typst
        unstable.keepassxc
      ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF/3EQ9XhwTdsWUSmpBfjqKxPFfeFg/RArJ1uZSZf3fm Surface"
      ];
    };
    gast = {
      isNormalUser = true;
      description = "Gast Account";
      password = "";
      inherit (raoul) extraGroups;
      openssh.authorizedKeys.keyFiles = [ (self + /generic/sshPubkeys/Surface_id_ed25519.pub) ];
    };
  };

  services.displayManager.autoLogin.user = "gast";
}
