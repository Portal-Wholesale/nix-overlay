{ lib, writeShellScriptBin }:

# Read-only Mac check against Portal's endpoint checklist. It calls macOS's
# own tools (fdesetup, pmset, sysadminctl, socketfilterfw, softwareupdate,
# spctl, nvram), so it runs only on Darwin.
(writeShellScriptBin "portal-device-check" (builtins.readFile ./portal-device-check.sh)).overrideAttrs
  (old: {
    meta = (old.meta or { }) // {
      description = "Read-only check of a Mac against Portal's endpoint security checklist";
      mainProgram = "portal-device-check";
      platforms = lib.platforms.darwin;
    };
  })
