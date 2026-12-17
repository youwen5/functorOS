{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.functorOS.programs.bulk;
  mkEnableOption' =
    desc:
    lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to enable ${desc}.
      '';
    };
in
{
  options.functorOS.programs.bulk = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.functorOS.programs.enable;
      description = ''
        Whether to enable installation of various useful programs in the system.
      '';
    };
    archiveTools.enable = mkEnableOption' "archive tools";
    instantMessaging.enable = mkEnableOption' "instant messengers";
    nixCliTools.enable = mkEnableOption' "Nix CLI helper tools and utilities";
    desktopApps.enable = mkEnableOption' "desktop applications like mail and file explorer";
    superintelligence.enable = mkEnableOption' "harnesses and wrappers for superintelligent oracles";
    misc.enable = mkEnableOption' "assorted uncategorized utilities";
  };

  config = lib.mkIf cfg.enable {
    services.arrpc.enable = cfg.instantMessaging.enable;
    programs.vesktop = lib.mkIf cfg.instantMessaging.enable {
      enable = true;
      settings = {
        arRPC = false;
        checkUpdates = false;
        customTitlebar = false;
        disableMinSize = true;
        minimizeToTray = true;
        tray = true;
        splashTheming = true;
        splashBackground = "#${config.lib.stylix.colors.base01}";
        splashColor = "#${config.lib.stylix.colors.base05}";
        hardwareAcceleration = true;
        discordBranch = "ptb";
      };
      vencord.settings = {
        autoUpdate = false;
        autoUpdateNotification = false;
        notifyAboutUpdates = false;
        useQuickCss = true;
        disableMinSize = true;
        useSystem = true;
        plugins = {
          FakeNitro.enabled = true;
          YoutubeAdblock.enabled = true;
          WhoReacted.enabled = true;
          SpotifyCrack.enabled = true;
          VolumeBooster.enabled = true;
          "WebRichPresence (arRPC)".enabled = true;
          PlatformIndicators.enabled = true;
        };
      };
    };

    programs.element-desktop.enable = lib.mkIf cfg.instantMessaging.enable true;

    home.packages =
      lib.optionals cfg.archiveTools.enable (
        with pkgs;
        [
          zip
          xz
          unzip
          p7zip
        ]
      )
      ++ lib.optionals cfg.nixCliTools.enable (
        with pkgs;
        [
          nurl
          nix-output-monitor
        ]
      )
      ++ lib.optionals cfg.misc.enable (
        with pkgs;
        [
          ffmpeg

          pciutils # lspci
          usbutils # lsusb

          ani-cli

          hledger
        ]
      )
      ++ lib.optionals cfg.superintelligence.enable (
        with pkgs;
        [
          codex
          opencode
          bubblewrap
        ]
      )
      ++ lib.optionals cfg.instantMessaging.enable (
        with pkgs;
        [
          signal-desktop
        ]
        ++ lib.optionals cfg.desktopApps.enable (
          with pkgs;
          [
            thunderbird
            nautilus
            nicotine-plus # soulseek client
            celluloid
            gapless # music player
            loupe # image viewer
            # bitwarden-desktop # password manager
          ]
          ++ lib.optionals pkgs.stdenv.targetPlatform.isx86_64 [
            sbctl
          ]
          ++ lib.optionals pkgs.stdenv.targetPlatform.isAarch64 [ ]
        )
      );
  };
}
