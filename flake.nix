{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self
    , nixpkgs
    , rust-overlay
    , ...
    }:

    let
      inherit (nixpkgs) lib;

      systems = [ "x86_64-linux" ];

      forAllSystems = f: lib.genAttrs systems (system: f {
        inherit system;
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ rust-overlay.overlays.default ];
          config = {
            allowUnfree = true;
            android_sdk.accept_license = true;
          };
        };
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
