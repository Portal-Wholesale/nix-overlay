final: prev: {
  # TEMPORARY: libvips 8.19 breaks imgproxy 4.0.27's tests and the vix 0.42 NIF.
  # Keep 8.18.x until imgproxy and vix support 8.19, then drop this.
  libvips_8_18 = prev.vips.overrideAttrs (old: rec {
    version = "8.18.8";
    src = final.fetchFromGitHub {
      owner = "libvips";
      repo = "libvips";
      tag = "v${version}";
      hash = "sha256-/5EcYcDuqZt8WXL5934o9ajdfD7E3tBGr+MYsvHM8sM=";
    };
  });
  beadbox = final.callPackage ./pkgs/beadbox { };
  beads = final.callPackage ./pkgs/beads { };
  beads_1_4 = final.callPackage ./pkgs/beads_1_4 { };
  bws = final.callPackage ./pkgs/bws { };
  cf = final.callPackage ./pkgs/cf { };
  codiff = final.callPackage ./pkgs/codiff { };
  crit = final.callPackage ./pkgs/crit { };
  dolt_2_9 = final.callPackage ./pkgs/dolt_2_9 { };
  fb-idb = final.callPackage ./pkgs/fb-idb { };
  idb-companion = final.callPackage ./pkgs/idb-companion { };
  imgproxy_4 = final.callPackage ./pkgs/imgproxy_4 { vips = final.libvips_8_18; };
  playwright-cli = final.callPackage ./pkgs/playwright-cli { };
  process-compose-mcp = final.callPackage ./pkgs/process-compose-mcp { };
  secretspec = final.callPackage ./pkgs/secretspec { };
  simslim = final.callPackage ./pkgs/simslim { };
  postgres-mcp = final.callPackage ./pkgs/postgres-mcp { };
  pgbot = final.callPackage ./pkgs/pgbot { };
  meat = final.callPackage ./pkgs/meat { };
  rustdesk = final.callPackage ./pkgs/rustdesk { };
  portal-device-check = final.callPackage ./pkgs/portal-device-check { };
  portal-nixbot-setup = final.callPackage ./pkgs/portal-nixbot-setup { };
}
