{ inputs, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.luca = import ./home/default.nix;
    extraSpecialArgs = { inherit inputs; };
  };
}