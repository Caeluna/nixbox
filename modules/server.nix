{ username, ... }:
{
  flake.modules.nixos.server = { config, lib, ... }: {
    # root chỉ đăng nhập bằng key, dùng để deploy từ xa
    services.openssh.settings.PermitRootLogin = lib.mkForce "prohibit-password";
    users.users.root.openssh.authorizedKeys.keys =
      config.users.users.${username}.openssh.authorizedKeys.keys;
  };
}
