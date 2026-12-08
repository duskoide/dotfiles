{
  description = "Home Manager configuration for pn";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # No nixpkgs.follows here, so the noctalia Cachix binary cache keeps hitting.
    luciole.url = "github:noctalia-dev/luciole";
    superfile = {
      url = "github:yorukot/superfile";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, superfile, luciole, ... }:
    let
      system = "x86_64-linux";
      username = "pn";
      mkHome = linkDotfiles: home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.${system};
        extraSpecialArgs = {
          inherit superfile linkDotfiles;
        };
        modules = [
          luciole.homeModules.default
          {
            programs.luciole = {
              enable = true;
              # Translucent like Thunar was; niri adds the blur (window-rule in niri/config.kdl).
              settings.browser.background_opacity = 0.75;
            };
          }
          ./home.nix
          ./shell.nix
        ];
      };
    in {
      # Standalone home-manager for non-NixOS machines (Fedora laptop, etc.)
      homeConfigurations.${username} = mkHome true;

      # Same as `pn` but without symlinking home-manager/config/* into ~ (see nix-only.sh)
      homeConfigurations."${username}-nolinks" = mkHome false;

    };
}
