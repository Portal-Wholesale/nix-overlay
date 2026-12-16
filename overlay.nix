final: prev: {
  beadbox = final.callPackage ./pkgs/beadbox { };
  beads = final.callPackage ./pkgs/beads { };
  bws = final.callPackage ./pkgs/bws { };
  cf = final.callPackage ./pkgs/cf { };
  codiff = final.callPackage ./pkgs/codiff { };
  crit = final.callPackage ./pkgs/crit { };
  fb-idb = final.callPackage ./pkgs/fb-idb { };
  idb-companion = final.callPackage ./pkgs/idb-companion { };
  imgproxy_4 = final.callPackage ./pkgs/imgproxy_4 { };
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
