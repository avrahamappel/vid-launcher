{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    { self
    , nixpkgs
    , ...
    }:

    let
      inherit (nixpkgs) lib;

      systems = [ "x86_64-linux" ];

      forAllSystems = f: lib.genAttrs systems (system: f {
        inherit system;
        pkgs = import nixpkgs { inherit system; };
      });
    in

    {
      defaultPackage = forAllSystems ({ pkgs, ... }: pkgs.callPackage ./. {
        version = builtins.concatStringsSep "-" [
          (builtins.substring 0 4 self.lastModifiedDate)
          (builtins.substring 4 2 self.lastModifiedDate)
          (builtins.substring 6 2 self.lastModifiedDate)
          (self.shortRev or self.dirtyShortRev or "unknown")
        ];
      });

      packages = forAllSystems ({ system, ... }: {
        default = self.defaultPackage.${system};
      });

      devShells = forAllSystems ({ system, ... }: {
        default = self.devShell.${system};
      });

      devShell = forAllSystems
        ({ system, ... }: self.defaultPackage.${system}.devShell);
    };
}
