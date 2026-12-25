# Dolt 2.9, for the bd serve trial (bd 1.4 needs Dolt >= 2.6). The pinned
# nixpkgs ships 2.8.x as `dolt`, and clan's production server stays on its own
# pin; this is a separate attribute so nothing that uses `dolt` moves.
# Based on nixpkgs' dolt package.
{
  fetchFromGitHub,
  icu,
  lib,
  buildGoModule,
}:

buildGoModule (finalAttrs: {
  pname = "dolt";
  version = "2.9.1";

  src = fetchFromGitHub {
    owner = "dolthub";
    repo = "dolt";
    tag = "v${finalAttrs.version}";
    hash = "sha256-wjBfAubG3fH5Y+KS8ki4cuNaRTpIlaWUXGkHvgy3RF8=";
  };

  modRoot = "./go";
  subPackages = [ "cmd/dolt" ];
  vendorHash = "sha256-qu+ewdZl1tDxVMtYP/QGGaBt2QNBTY5D+GW2mNN5Ds4=";
  proxyVendor = true;
  doCheck = false;

  buildInputs = [ icu ];

  meta = {
    description = "Relational database with version control and CLI a-la Git";
    mainProgram = "dolt";
    homepage = "https://github.com/dolthub/dolt";
    license = lib.licenses.asl20;
  };
})
