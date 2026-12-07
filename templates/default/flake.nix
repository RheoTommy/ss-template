{
  description = "Slide deck built with ss";

  inputs = {
    ss-template.url = "github:RheoTommy/ss-template";
  };

  outputs =
    { ss-template, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f:
        builtins.listToAttrs (
          map (system: {
            name = system;
            value = f system;
          }) systems
        );
    in
    {
      devShells = forAllSystems (system: {
        default = ss-template.lib.mkSlideShell { inherit system; };
      });
    };
}
