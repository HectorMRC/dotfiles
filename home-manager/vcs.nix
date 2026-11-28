{ lib, ... }:
{
  options.version-control-system = with lib; {
    user = mkOption {
      type = types.submodule {
        options = {
          name = mkOption {
            type = types.nonEmptyStr;
          };
          email = mkOption {
            type = types.nonEmptyStr;
          };
        };
      };
    };
    extraTools = mkOption {
      type = types.listOf (
        types.enum [
          "jj"
        ]
      );
    };
  };
}
