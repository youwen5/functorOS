{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.functorOS.desktop;
in
{
  options.functorOS.desktop = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.functorOS.enable;
      description = ''
        Whether to enable the functorOS desktop environment.
      '';
    };
    niri.enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to enable Niri. Sets up an opinionated configuration at the system and user level.
      '';
    };
    niri.hdr = {
      enable = lib.mkEnableOption "experimental HDR support in Niri";
      outputs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "DP-1" ];
        description = "Niri output names to switch to HDR for fullscreen HDR content.";
      };
    };
    niri.performative = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to enable expressive Niri animations and window and panel styling.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    programs.niri = {
      enable = cfg.niri.enable;
      useNautilus = cfg.niri.enable;
      package = if cfg.niri.hdr.enable then pkgs.niri-hdr else pkgs.niri;
    };

    environment.systemPackages = lib.mkIf cfg.niri.enable [ pkgs.xwayland-satellite ];

    niri-flake.cache.enable = false;

    systemd.user.services.niri-flake-polkit.enable = false;

    services.xserver.enable = false;

    services.xserver = {
      xkb.layout = "us";
      xkb.variant = "";
    };
  };
}
