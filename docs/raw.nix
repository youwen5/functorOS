{
  lib,
  nixosOptionsDoc,
  pkgs,
  sourceUrl,
}:
let
  nixos = lib.evalModules {
    modules = [ ../modules/default.nix ];
    specialArgs = { inherit pkgs; };
  };

  homeManager = lib.evalModules {
    modules = [
      ../hm/modules/default.nix
      { _module.check = false; }
    ];
    specialArgs = {
      inherit pkgs;
      osConfig = nixos.config;
    };
  };

  declarationLink =
    declaration:
    let
      path = lib.removePrefix "${toString ../.}/" (toString declaration);
      name = if builtins.pathExists "${declaration}/default.nix" then "${path}/default.nix" else path;
    in
    {
      inherit name;
      url = "${sourceUrl}/${name}";
    };

  renderOptions =
    options:
    (nixosOptionsDoc {
      options = removeAttrs options [ "_module" ];
      transformOptions = opt: opt // { declarations = map declarationLink opt.declarations; };
    }).optionsCommonMark;
in
{
  nixos = renderOptions nixos.options;
  homeManager = renderOptions homeManager.options;
}
