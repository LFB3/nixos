{ inputs, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    users.luca = import ./home/default.nix;
    extraSpecialArgs = { inherit inputs; };
  };
}
