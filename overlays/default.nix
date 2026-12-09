{
  pkgs,
  functorOSInputs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
in
# stablepkgs = inputs.stablepkgs.legacyPackages.${pkgs.system};
{
  nixpkgs.overlays = [
    (import ../pkgs { inherit pkgs; })

    (self: super: {
      gnome = super.gnome.overrideScope (
        gself: gsuper: {
          nautilus = gsuper.nautilus.overrideAttrs (nsuper: {
            buildInputs =
              nsuper.buildInputs
              ++ (with super.gst_all_1; [
                gst-plugins-good
                gst-plugins-bad
              ]);
          });
        }
      );
      niri-hdr = super.niri.overrideAttrs (old: {
        src = super.fetchFromGitHub {
          owner = "dividebysandwich";
          repo = "niri";
          rev = "2516a83b3eef5f3a766af5113244357a11e255a6";
          hash = "sha256-Y8X2bTuboCAQ9E67ri9kTMkzBYU+1o3iCHCOVWctxLo=";
        };
        cargoHash = "sha256-/XGi9SRWfCBQLY+O7004gGeKYgeoShz95axXOd2EZjU=";
        # This branch's Cargo.toml expects its HDR-capable Smithay at ../smithay.
        postPatch = old.postPatch + ''
          ln -s ${
            super.fetchFromGitHub {
              owner = "dividebysandwich";
              repo = "smithay";
              rev = "57c805c8e6d0b34601b07d89053b376905008d8a";
              hash = "sha256-sYvo5fPPrf6y2vFI8TbgTfTfNxeVEmzTB+BrqGS7l8o=";
            }
          } ../smithay
        '';
        env = old.env // {
          NIRI_BUILD_COMMIT = "2516a83b";
        };
      });
      wl-kbptr = super.wl-kbptr.overrideAttrs {
        version = "0-unstable-2026-10-23";
        src = super.fetchFromGitHub {
          owner = "moverest";
          repo = "wl-kbptr";
          rev = "6ef84f398816b7a007ba969047e43d095f332175";
          hash = "sha256-nprdHawJqZK0zL0XcHuxmJquDLPKjl1z0rx5cRbkDe0=";
        };
      };
    })
  ];
}
