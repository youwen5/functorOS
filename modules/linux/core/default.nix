{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.functorOS.system.core;
in
{
  options.functorOS.system.core = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.functorOS.enable;
      description = ''
        Whether to enable core functorOS system utilities and configurations (such as security policies, Nix options, etc)
      '';
    };
    replaceSudoWithRun0 = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to replace fully sudo with systemd-run0, systemd's replacement for sudo. Unlike sudo, sudo-rs, or doas (dedicated openbsd application subexecutor), run0 is not a setuid program and relies solely on existing polkit privilege escalation infrastructure, reducing attack surface of the machine.
      '';
    };
    waylandFixes = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to enable some Wayland fixes, like setting NIXOS_OZONE_WL to hint Electron apps to use the Wayland windowing system.
      '';
    };
    nixSaneDefaults = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to set sane defaults for Nix, such as optimization and automatic garbage collection.
      '';
    };
    nixTrustWheel = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to allow any user in the group `wheel` to manipulate the Nix store.

        WARNING: Enabling this option is equivalent to passwordless sudo, so any process running as your user can escalate to root at any time.
      '';
    };
    useNh = lib.mkOption {
      type = lib.types.bool;
      default = cfg.nixSaneDefaults;
      description = ''
        Whether to enable the `nh` cli (yet another Nix helper), a reimplementation of some core NixOS utilities like nix-collect-garbage and nixos-rebuild. If enabled, automatic garbage collection will use `nh` instead of `nix-collect-garbage` and will be able to garbage collect `result` symlinks.
      '';
    };
    suppressWarnings = lib.mkEnableOption "suppress warnings";
    bluetooth.enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to enable bluetooth and blueman.
      '';
    };
    uutils.enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to replace GNU coreutils with Rust uutils
      '';
    };
    chinaOptimizations = lib.mkEnableOption "optimizations for Nix operations in Mainland China. e.g. use the Tsinghua University binary cache, set firewall options to tunnel Nix binary cache operations past Mullvad VPN to preven throttling.";
    customOSName = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      description = ''
        Whether to set the OS string to functorOS instead of NixOS. This means tools like neofetch/fastfetch will report your operating system as functorOS rather than NixOS. Note that we also patch fastfetch to display a custom logo if this is enabled.
      '';
    };
  };

  options.system.nixos.codeName = lib.mkOption {
    readOnly = false;
    internal = true;
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      environment.systemPackages =
        (with pkgs; [
          wget
          git
          curl
        ])
        ++ [
          config.functorOS.defaultEditor
        ];

      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          icu
          libxtst
          libxi
        ];
      };

      programs.command-not-found.enabled = true;
      programs.comma.enable = true;

      services.upower.enable = true;

      services.power-profiles-daemon.enable = true;

      services.gnome.gnome-keyring.enable = true;

      services.resolved.enable = true;

      boot.tmp.cleanOnBoot = true;

      hardware.enableRedistributableFirmware = true;

      programs.gnupg.agent = {
        enable = true;
        enableSSHSupport = true;
      };

      programs.dconf.enable = true;

      programs.fish.enable = true;

      services.gvfs.enable = true;
    })
    (lib.mkIf cfg.uutils.enable {
      environment.systemPackages = [
        (lib.hiPrio pkgs.uutils-coreutils-noprefix)
      ];
    })
    (lib.mkIf cfg.waylandFixes {
      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1";
      };
    })
    (lib.mkIf cfg.replaceSudoWithRun0 {
      security.polkit.persistentAuthentication = true;
      security.run0.enable = true;
      security.run0.persistentAuth.enable = true;
      security.run0.sudo-shim.enable = true;
      security.sudo.enable = false;
    })
    (lib.mkIf cfg.nixSaneDefaults {
      nix = {
        gc = lib.mkIf (!cfg.useNh) {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 14d";
        };

        optimise.automatic = true;
        # Free up to 1GiB when there is less than 100MiB left
        extraOptions = ''
          min-free = ${toString (100 * 1024 * 1024)}
          max-free = ${toString (1024 * 1024 * 1024)}
        '';

        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          substituters = [ "https://nix-community.cachix.org" ];
          trusted-public-keys = [ "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=" ];
        };

        channel.enable = false;
      };
    })
    (lib.mkIf cfg.nixTrustWheel {
      nix.settings.trusted-users = [ "@wheel" ];
    })
    (lib.mkIf cfg.chinaOptimizations {
      nix.settings.substituters = [
        "https://mirrors4.tuna.tsinghua.edu.cn/nix-channels/store?priority=1"
      ];
    })
    (lib.mkIf cfg.customOSName {
      system.nixos = {
        distroName = "functorOS";
        distroId = "functoros";
        vendorName = "functor.systems";
        vendorId = "functorsystems";
        codeName = "Zardini";
      };
    })
    (lib.mkIf cfg.useNh {
      programs.nh = {
        enable = true;
        clean = lib.mkIf cfg.nixSaneDefaults {
          enable = true;
          extraArgs = "--keep-since 4d --keep 3";
        };
        flake = config.functorOS.flakeLocation;
      };
    })
    (lib.mkIf (config.functorOS.formFactor == "laptop") {
      # services.tlp = {
      #   enable = true;
      #
      #   # due to a new default on tlp 1.9, powerful laptops will have their fans
      #   # run at maximum speed, resulting in severe degradation and rendering the system practically unusable;
      #   # this setting overrides the default behavior to use a sane fan profile.
      #   # for more information, see https://github.com/linrunner/TLP/issues/840
      #   settings = {
      #     PLATFORM_PROFILE_ON_AC = "balanced-performance";
      #     PLATFORM_PROFILE_ON_BAT = "balanced-performance";
      #   };
      # };
      programs.brightnessctl.enable = true;
    })
    (lib.mkIf cfg.bluetooth.enable {
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
        
        # BlueZ 5.87 drops cached A2DP endpoints on reconnect. Only bluetoothd needs the fix.
        package = lib.mkIf (pkgs.bluez.version == "5.87") (
          lib.mkDefault (
            pkgs.bluez.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [
                (pkgs.fetchurl {
                  name = "bluez-fix-a2dp-endpoint-cache.patch";
                  url = "https://github.com/bluez/bluez/commit/b7d71e5067856b0daf2f1f73b3fc95483236610e.patch";
                  hash = "sha256-xwiE0vJLVuXJL9o0PMkGPzPp/ugQWEStkpB0mfYjeYA=";
                })
              ];
            })
          )
        );
      };
      services.blueman.enable = true;
    })
    (lib.mkIf (!cfg.suppressWarnings && cfg.useNh && config.functorOS.flakeLocation == "") {
      warnings = [
        ''
          The `nh` CLI is enabled but `functorOS.flakeLocation` is not set. It
          is recommended that you set this option to the absolute file path of
          your configuration flake so that `nh` can work without specifying the
          flake path every time. You can disable this warning by setting
          `functorOS.system.core.suppressWarnings`.
        ''
      ];
    })
  ];
}
