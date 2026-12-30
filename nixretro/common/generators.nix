{ lib }:
{
  toPegasusSettings =
    settings:
    let
      valueToString =
        value: if builtins.isBool value then if value then "yes" else "no" else toString value;

      flatten =
        prefix: value:
        if builtins.isAttrs value then
          builtins.concatLists (
            map (
              name:
              let
                key = if prefix == "" then name else "${prefix}.${name}";
              in
              flatten key value.${name}
            ) (builtins.attrNames value)
          )
        else
          [ "${prefix}: ${valueToString value}" ];

      lines = flatten "" settings;
    in
    assert builtins.isAttrs settings;
    if lines == [ ] then "" else builtins.concatStringsSep "\n" lines + "\n";
}
