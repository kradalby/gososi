# callPackage-style, so `.override { buildGoModule = …; }` swaps the Go.
{ lib, buildGoModule }:
buildGoModule (finalAttrs: {
  pname = "gososi";
  version = "0-unstable-2026-12-01";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./go.mod
      ./go.sum
      (lib.fileset.fileFilter (f: f.hasExt "go") ./.)
      ./proj/testdata
      ./sosi/testdata
    ];
  };
  vendorHash = "sha256-+5uibNyJRLWlE0hE55NCOZ3zbucrbtr64Emtr8x125Q=";
  meta.mainProgram = "geojson2sosi";
})
