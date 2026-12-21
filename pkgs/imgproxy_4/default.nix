# imgproxy v4, for the CMS dev stack and clan's staging imgproxy, so they run
# the major version production runs (Portal-Wholesale/tofu
# modules/aws/constants/imgproxy-image.json, tofu-r5w). nixpkgs still ships
# 3.31.3 as `imgproxy`; this is a separate attribute so consumers switch on
# purpose. Based on nixpkgs' imgproxy package. v4 needs Go >= 1.27.4 and
# libvips >= 8.15 (built against libvips_8_18, see overlay.nix).
{
  lib,
  buildGo127Module,
  go_1_27,
  fetchurl,
  fetchFromGitHub,
  pkg-config,
  vips,
  gobject-introspection,
  stdenv,
  libunwind,
}:

let
  # go.mod and vendored modules (lefthook) require go >= 1.27.4, and nixpkgs
  # builds with GOTOOLCHAIN=local. The cms and clan nixpkgs pins have go_1_27
  # at 1.27.3, so take the 1.27.4 patch release there; a nixpkgs that already
  # has it is used as is. Drop this once both pins carry go_1_27 >= 1.27.4.
  go =
    if lib.versionAtLeast go_1_27.version "1.27.4" then
      go_1_27
    else
      go_1_27.overrideAttrs (_: {
        version = "1.27.4";
        src = fetchurl {
          url = "https://go.dev/dl/go1.27.4.src.tar.gz";
          hash = "sha256-c8+4VxrsDAEXdofbhxY9Rqog6XeWcncokaoXZU2aYJk=";
        };
      });

  # The tests read images from the testdata/test-images submodule, whose
  # .gitmodules URL is SSH; fetch that public repo at the pinned commit.
  testImages = fetchFromGitHub {
    owner = "imgproxy";
    repo = "test-images";
    rev = "8d681062e0a6e3ce278804da3d15cdc25804ddd5";
    hash = "sha256-QBXAEjvhuFFDbWj1RIETc1pLwkNfyRizAZFZLwWPKSk=";
  };
in
(buildGo127Module.override { inherit go; }) (finalAttrs: {
  pname = "imgproxy";
  version = "4.0.27";

  src = fetchFromGitHub {
    owner = "imgproxy";
    repo = "imgproxy";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ntusd/zzBDK/ZRBOtW15xKpe1QJAOsVEgUknIBd+77A=";
  };

  vendorHash = "sha256-QULisDX3GLXmSFXElg+sJ3+tHbn0PvPkXJzClf97y+8=";

  # v4 moved main to ./cli (upstream builds `-o imgproxy ./cli`).
  subPackages = [ "cli" ];

  __darwinAllowLocalNetworking = true;

  nativeBuildInputs = [
    pkg-config
    gobject-introspection
  ];

  buildInputs = [ vips ] ++ lib.optionals stdenv.hostPlatform.isDarwin [ libunwind ];

  postPatch = ''
    rmdir testdata/test-images 2>/dev/null || true
    cp -r ${testImages} testdata/test-images
    chmod -R u+w testdata/test-images
  '';

  preBuild = ''
    export CGO_LDFLAGS_ALLOW='-(s|w)'
  '';

  # subPackages limits the build, not the tests: run them for every package.
  preCheck = ''
    export subPackages="./..."
  '';

  postInstall = ''
    mv $out/bin/cli $out/bin/imgproxy
  '';

  # These compare output against perceptual hashes made with imgproxy's own
  # Docker build of libvips and its loaders, and drift with nixpkgs' libvips:
  # TestMatrix only for conversions to GIF and HEIC (distance 1.3-2.6 vs a 0.5
  # limit), TestWatermarkAnimation for watermarks on animated images. Portal
  # outputs neither GIF nor HEIC (WebP, keeping JPEG/PNG for some callers) and
  # uses no watermarks. Every other test runs.
  checkFlags = [ "-skip=^(TestMatrix|TestWatermark)$/^(TestMatrix|TestWatermarkAnimation)$" ];

  meta = {
    description = "Fast and secure on-the-fly image processing server written in Go";
    mainProgram = "imgproxy";
    homepage = "https://imgproxy.net";
    changelog = "https://github.com/imgproxy/imgproxy/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
  };
})
