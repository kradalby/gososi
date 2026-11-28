{
  description = "gososi";

  # Placeholders so a plain flake can `inputs.gososi.inputs.go.follows`; the
  # real inputs are tack pins (.tack/pins.toml), moved by `tack update`.
  inputs = {
    empty = {
      url = "file+https://raw.githubusercontent.com/NixOS/nixpkgs/619c39f6eac5d1ed6b8f073a9414baf7034b2356/nixos/tests/empty-file";
      flake = false;
    };
    nixpkgs.follows = "empty";
    go.follows = "empty";
    flake-utils.follows = "empty";
  };

  outputs =
    { ... }@args:
    let
      inputs = (import ./.tack) {
        overrides = args.tackOverrides or { };
        flakeInputs = args;
      };
      inherit (inputs) nixpkgs flake-utils kranix;
      kn = kranix.lib;
      callApp = pkgs: kn.callGoApp pkgs inputs.go ./package.nix { };
      common = pkgs: {
        inherit pkgs;
        root = ./.;
        pname = "gososi";
        vendorHash = "sha256-+5uibNyJRLWlE0hE55NCOZ3zbucrbtr64Emtr8x125Q=";
        # go.dev's newest Go; nixpkgs lags it.
        goSource = inputs.go;
        package = callApp pkgs;
      };
    in
    {
      overlays.default = final: _prev: {
        gososi = callApp final;
      };
    }
    # eachDefaultSystem still lists x86_64-darwin, which nixpkgs 26.11 dropped:
    # evaluating any output for it throws.
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        common' = common pkgs;
        tools = kn.goDevTools common';
      in
      {
        packages.default = common'.package;

        formatter = kn.formatter common';

        checks = {
          build = common'.package;
          golangci-lint = kn.goLint common';
          formatting = kn.goFormat common';
        };

        devShells.default = pkgs.mkShell {
          packages = [
            tools.go
            tools.golangci-lint
            tools.gofumpt
            tools.gopls
            tools.gotools
            # Runs whatever `go` is on PATH, so nixpkgs' build is fine.
            pkgs.gotestsum
            pkgs.prek
          ];
          shellHook = ''
            # Never fetch a toolchain: a go.mod ahead of the pinned Go must be a
            # loud error, not a silent download from go.dev outside the store.
            export GOTOOLCHAIN=local
          '';
        };
      }
    );
}
