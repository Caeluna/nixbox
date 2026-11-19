{ inputs, ... }:
{
  perSystem =
    { system, ... }:
    let
      pkgs = inputs.nixpkgs.legacyPackages.${system};
    in
    {
      # Dùng cho `nix fmt`
      formatter = pkgs.nixfmt-tree;

      # Checks cho CI
      checks = {
        formatting =
          pkgs.runCommand "check-nixfmt"
            {
              nativeBuildInputs = [
                pkgs.nixfmt
                pkgs.findutils
              ];
            }
            ''
              find ${inputs.self} -name '*.nix' \
                -not -name 'hardware-configuration.nix' \
                -print0 | xargs -0 -n 1 nixfmt --check
              touch $out
            '';

        deadnix =
          pkgs.runCommand "check-deadnix"
            {
              nativeBuildInputs = [
                pkgs.deadnix
                pkgs.findutils
              ];
            }
            ''
              find ${inputs.self} -name '*.nix' \
                -not -name 'hardware-configuration.nix' \
                -print0 | xargs -0 deadnix --fail
              touch $out
            '';
      };
    };
}
