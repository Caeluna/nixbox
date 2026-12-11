{ inputs, username, ... }:
{
  flake.modules.nixos.desktop-un = { pkgs, ... }: {
    imports = [
      inputs.umbriel.nixosModules.default
      inputs.noctalia.nixosModules.default
    ];
    programs.umbriel.enable = true;
    nix.settings = {
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://umbriel.cachix.org"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      ];
    };
    environment.systemPackages = with pkgs; [
      wayland
      qt6.qtwayland
      glib
    ];
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ username ];
      # settings.session.default = "umbriel";
    };
    security.polkit.enable = true;

    # Secret Service for credential storage and automatic unlock via PAM
    services.oo7.enable = true;
    security.pam.services.greetd.oo7.enable = true;

    # recommended services for noctalia
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;
    home-manager.users.${username} = {
      imports = [
        inputs.noctalia.homeModules.default
        inputs.umbriel.homeModules.default
        inputs.luciole.homeModules.default
      ];
      programs.umbriel.enable = true;
      programs.noctalia.enable = true;
      programs.luciole.enable = true;
    };
  };
  flake.modules.nixos.fonts = { pkgs, ... }: {
    fonts = {
      enableDefaultPackages = true;
      fontDir.enable = true;
      fontconfig = {
        enable = true;
      };
      packages = with pkgs; [
        corefonts
        vista-fonts
        liberation_ttf
        carlito
        caladea
        cascadia-code
        jetbrains-mono
        fira-code
        hack-font
        nerd-fonts.jetbrains-mono
        inter
        roboto
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji
        font-awesome
      ];
    };
  };
  flake.modules.nixos.fcitx5 =
    { pkgs, lib, ... }:
    let
      ngosen-nogui =
        inputs.ngosen.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
          (old: {
            pname = "fcitx5-ngosen-nogui";

            # Bỏ cửa sổ cài đặt Python (kèm ngosen-check, ngosen-save-log)
            postPatch = (old.postPatch or "") + ''
              sed -i '/add_subdirectory(settings-gui)/d' CMakeLists.txt
            '';

            # python3 thường chỉ dùng lúc dựng, không có PyQt6/Qt lúc chạy
            nativeBuildInputs = with pkgs; [
              cargo
              cmake
              gettext
              kdePackages.extra-cmake-modules
              librsvg
              ninja
              pkg-config
              python3
              rustc
            ];
            buildInputs = with pkgs; [
              fcitx5
              kdePackages.extra-cmake-modules
            ];

            # Test settings_gui_install cần phần vừa bỏ
            doCheck = false;

            # Bỏ wrapQtApp cho fcitx5-ngosen-settings, chỉ giữ rpath libxcb
            postFixup = ''
              patchelf --add-rpath ${lib.makeLibraryPath [ pkgs.libxcb ]} $out/lib/fcitx5/libngosen.so
            '';
          });
    in
    {
      i18n.inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5.addons = [ ngosen-nogui ];
      };
    };
}
