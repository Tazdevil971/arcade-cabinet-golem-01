{
  pkgs,
  lib,
  ...
}:
let
  json-strong-typing = pkgs.python3.pkgs.buildPythonPackage rec {
    pname = "json-strong-typing";
    version = "0.5.0";

    src = pkgs.fetchFromGitHub {
      owner = "hunyadi";
      repo = "strong_typing";
      rev = version;
      sha256 = "sha256-bh4qt0HbSMmBI0+MmhUZAzg5UCeaUgsZBjxnJ0thMd4=";
    };

    doCheck = false;
    pyproject = true;
    build-system = with pkgs.python3.pkgs; [
      setuptools
      wheel
    ];

    dependencies = with pkgs.python3.pkgs; [
      jsonschema
      typing-extensions
    ];
  };

  python = pkgs.python3.withPackages (ps: [
    ps.watchdog
    json-strong-typing
  ]);

  withConfig =
    config:
    pkgs.writeShellScriptBin "skyscraper-watcher" (
      let
        configJson = lib.toJSON config;
        configShell = lib.escapeShellArg configJson;
        configEnv = lib.optionalString (config != null) "WATCHER_CONFIG=${configShell}";
      in
      ''
        ${configEnv} \
        exec ${python}/bin/python ${./skyscraper-watcher.py}
      ''
    )
    // {
      inherit withConfig;
    };
in
(withConfig null)
