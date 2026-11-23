{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem =
    { inputs', ... }:
    let
      pkgs = inputs'.nixpkgs.legacyPackages;
    in
    {
      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
        settings.global.excludes = [ "hardware-configuration.nix" ];
      };

      # deadnix là lint, giữ riêng để không tự sửa code khi `nix fmt`
      checks.deadnix = pkgs.runCommand "check-deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
        deadnix --fail --no-lambda-pattern-names \
          --exclude ${inputs.self}/hosts/*/hardware-configuration.nix \
          ${inputs.self}
        touch $out
      '';
    };
}
