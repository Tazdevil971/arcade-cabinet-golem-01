# Taken from https://github.com/kiriwalawren/nixflix/blob/main/lib/secrets/default.nix
{ lib }:
let
  secretOr =
    type:
    lib.types.oneOf [
      type
      (lib.types.submodule {
        options._secret = lib.mkOption {
          type = lib.types.oneOf [
            lib.types.nonEmptyStr
            lib.types.path
          ];
          description = "Path to a file containing the secret value";
        };
      })
    ];
in
{
  mkSecretOption =
    {
      default ? null,
      defaultText ? null,
      example ? null,
      description ? null,
      nullable ? false,
      type ? null,
    }:
    lib.mkOption {
      inherit
        default
        defaultText
        example
        description
        ;
      type = if nullable then lib.types.nullOr (secretOr type) else (secretOr type);
    };

  toShellValue =
    value:
    if (builtins.isAttrs value) && (value ? _secret) && !(value ? __unfix__) then
      "$(cat ${lib.escapeShellArg value._secret})"
    else
      "${lib.escapeShellArg (toString value)}";
}
