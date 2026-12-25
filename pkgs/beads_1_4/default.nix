# bd (Beads) 1.4, for the bd serve trial. `beads` stays on 1.3.4 for the shared
# portal_cms database (1.4's schema migration is one-way), so this is a separate
# attribute whose binary is installed as `bd-next`, to sit on PATH next to bd.
# It runs against dolt_2_9.
{
  lib,
  buildGoModule,
  dolt_2_9,
  fetchFromGitHub,
  icu,
  makeBinaryWrapper,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}:

buildGoModule (finalAttrs: {
  pname = "beads-next";
  version = "1.4.2";

  src = fetchFromGitHub {
    owner = "gastownhall";
    repo = "beads";
    tag = "v${finalAttrs.version}";
    hash = "sha256-fWNbwm9yVvrroCy4KrhOcdc2YLdLiAzqFkrvkNhpSI4=";
  };

  vendorHash = "sha256-32x9AJP24oy8AFxvdm+ytskKIj2jFCdMr3ZizrLW4YQ=";

  subPackages = [ "cmd/bd" ];

  ldflags = [
    "-s"
    "-w"
  ];

  buildInputs = [ icu ];

  nativeBuildInputs = [
    makeBinaryWrapper
  ];

  # Upstream's suite runs ~25 minutes of embedded-Dolt subprocess tests and
  # needs sandbox-specific skips; upstream CI already qualifies each release.
  doCheck = false;

  # Installed as bd-next so it can sit on PATH next to bd 1.3.4. No shell
  # completions: they would register under bd and collide with beads.
  postInstall = ''
    mv $out/bin/bd $out/bin/bd-next
    wrapProgram $out/bin/bd-next \
      --prefix PATH : ${lib.makeBinPath [ dolt_2_9 ]}
  '';

  nativeInstallCheckInputs = [
    versionCheckHook
    writableTmpDirAsHomeHook
  ];
  versionCheckProgramArg = "version";
  doInstallCheck = true;

  meta = {
    description = "Lightweight memory system for AI coding agents with graph-based issue tracking";
    homepage = "https://github.com/gastownhall/beads";
    license = lib.licenses.mit;
    mainProgram = "bd-next";
  };
})
