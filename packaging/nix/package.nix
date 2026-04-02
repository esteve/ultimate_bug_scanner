{
  lib,
  stdenv,
  fetchFromGitHub,
  makeWrapper,
  nix-update-script,
  ast-grep,
  bash,
  coreutils,
  curl,
  findutils,
  gawk,
  git,
  gnugrep,
  gnused,
  jq,
  python3,
  ripgrep,
  rsync,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "ultimate-bug-scanner";
  version = "5.0.7";

  src = fetchFromGitHub {
    owner = "Dicklesworthstone";
    repo = "ultimate_bug_scanner";
    rev = "v${finalAttrs.version}";
    hash = "sha256-nSKqsNoT5TuGeB3+IXOaPJBqls/5KIBdkYbIi1sLrwE=";
  };

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    # Install the main ubs meta-runner script
    install -Dm755 ubs "$out/bin/ubs"

    # Bundle all language scanner modules (prevents network download at runtime)
    for mod in modules/ubs-*.sh; do
      install -Dm755 "$mod" "$out/share/ubs/modules/$(basename "$mod")"
    done

    # Bundle AST-level helper assets (Python, Go, JS)
    for helper in modules/helpers/*; do
      install -Dm644 "$helper" "$out/share/ubs/modules/helpers/$(basename "$helper")"
    done

    # Install documentation
    install -Dm644 README.md "$out/share/doc/ultimate-bug-scanner/README.md"

    # Wrap the binary to inject runtime dependencies into PATH and set defaults
    wrapProgram "$out/bin/ubs" \
      --prefix PATH : ${lib.makeBinPath [
        ast-grep
        bash
        coreutils
        curl
        findutils
        gawk
        git
        gnugrep
        gnused
        jq
        python3
        ripgrep
        rsync
      ]} \
      --set-default MODULE_DIR "$out/share/ubs/modules" \
      --set-default UBS_NO_AUTO_UPDATE "1"

    runHook postInstall
  '';

  doInstallCheck = true;

  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/ubs --version | grep -q "${finalAttrs.version}"
    $out/bin/ubs --help 2>&1 | grep -q "scan"
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Multi-language static analysis tool for finding bugs and security issues";
    longDescription = ''
      Ultimate Bug Scanner (ubs) is a multi-language static analysis meta-runner
      that dispatches language-specific scanning modules concurrently, merges
      their outputs, and reports findings in text, JSON, or SARIF format.

      Supported languages: JavaScript/TypeScript, Python, C/C++, Rust, Go, Java,
      Ruby, Swift, and C#.

      Detects real bugs and security issues using fast regex/heuristic-based
      analysis modules, each tailored to language-specific bug patterns. Runs in
      under a second on targeted files and supports CI integration with
      --fail-on-warning mode.

      Note: Full Go analysis (resource lifecycle checking) requires the Go
      toolchain in your PATH. Without it, Go scanning falls back to
      regex-based heuristics.
    '';
    homepage = "https://github.com/Dicklesworthstone/ultimate_bug_scanner";
    license = {
      fullName = "MIT License with OpenAI/Anthropic Rider";
      url = "https://github.com/Dicklesworthstone/ultimate_bug_scanner/blob/main/LICENSE";
      free = true;
      redistributable = true;
    };
    maintainers = [ ];
    platforms = lib.platforms.unix;
    mainProgram = "ubs";
  };
})
