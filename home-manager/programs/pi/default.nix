{
  config,
  lib,
  root,
  ...
}:
let
  cfg = config.programs.pi-coding-agent;

  # One topic per file; tool-specific rules live in each extension's promptGuidelines.
  contextDir = root + /pi/context;
  context = builtins.concatStringsSep "\n" (
    map builtins.readFile [
      (contextDir + "/questions.md")
      (contextDir + "/tool-usage.md")
      (contextDir + "/version-control.md")
      (contextDir + "/writing.md")
      (contextDir + "/learning.md")
    ]
  );

  skills = root + /pi/skills;

  inherit (config.palette) colors;

  # Every color is derived from the palette; nothing is inherited from pi's
  # built-in themes.
  theme = {
    "$schema" =
      "https://raw.githubusercontent.com/earendil-works/pi/main/packages/coding-agent/src/modes/interactive/theme/theme-schema.json";
    name = "palette";

    vars = {
      inherit (colors) primary;
      inherit (colors) secondary;
      inherit (colors) sunken;
      inherit (colors) background;
      inherit (colors) surface;
      inherit (colors) foreground;
      foregroundMuted = colors.foreground-muted;
      foregroundDisabled = colors.foreground-disabled;
      inherit (colors) border;
      inherit (colors) success;
      inherit (colors) warning;
      inherit (colors) error;
      inherit (colors) info;
      inherit (colors) accent;
    };

    colors = {
      # Core UI
      accent = "accent";
      border = "border";
      borderAccent = "primary";
      borderMuted = "border";
      success = "success";
      error = "error";
      warning = "warning";
      muted = "foregroundMuted";
      dim = "foregroundDisabled";
      text = "foreground";
      thinkingText = "foregroundMuted";

      # Backgrounds & content
      selectedBg = "surface";
      scrollbarTrack = "surface";
      scrollbarThumb = "foregroundDisabled";
      searchMatchBg = "border";
      searchMatchText = "foreground";
      userMessageBg = "surface";
      userMessageText = "foreground";
      customMessageBg = "surface";
      customMessageText = "foreground";
      customMessageLabel = "accent";
      toolPendingBg = "sunken";
      toolSuccessBg = "sunken";
      toolErrorBg = "sunken";
      toolTitle = "foreground";
      toolOutput = "foregroundMuted";

      # Markdown
      mdHeading = "primary";
      mdLink = "info";
      mdLinkUrl = "foregroundDisabled";
      mdCode = "accent";
      mdCodeBlock = "secondary";
      mdCodeBlockBorder = "foregroundDisabled";
      mdQuote = "foregroundMuted";
      mdQuoteBorder = "foregroundDisabled";
      mdHr = "foregroundDisabled";
      mdListBullet = "primary";

      # Diffs
      toolDiffAdded = "success";
      toolDiffRemoved = "error";
      toolDiffContext = "foregroundMuted";

      # Syntax highlighting
      syntaxComment = "foregroundDisabled";
      syntaxKeyword = "error";
      syntaxFunction = "success";
      syntaxVariable = "info";
      syntaxString = "success";
      syntaxNumber = "accent";
      syntaxType = "warning";
      syntaxOperator = "primary";
      syntaxPunctuation = "foregroundMuted";

      # Thinking level borders
      thinkingOff = "border";
      thinkingMinimal = "foregroundDisabled";
      thinkingLow = "info";
      thinkingMedium = "success";
      thinkingHigh = "warning";
      thinkingXhigh = "primary";
      thinkingMax = "error";

      # Modes
      bashMode = "success";
    };

    # /export HTML output
    export = {
      pageBg = colors.sunken;
      cardBg = colors.background;
      infoBg = colors.surface;
    };
  };
in
{
  options.pi = with lib; {
    skills = mkOption {
      type = types.listOf types.path;
      description = "Skill directories to install.";
    };
    mcpServers = mkOption {
      type = types.attrsOf types.attrs;
      description = "MCP servers, by name.";
    };
  };

  config.pi = {
    skills = [
      (skills + "/address-pr-review")
      (skills + "/backend-architecture")
      (skills + "/code-review")
      (skills + "/nix-flake")
      (skills + "/pr-description")
      (skills + "/pr-explain")
    ];

    mcpServers.exa = {
      url = "https://mcp.exa.ai/mcp";
      description = "Exa web search and code context";
      exposure = "deferred";
      toolExposure.web_search_exa = "direct";
    };
  };

  config = {
    programs.pi-coding-agent = {
      enable = true;
      inherit context;

      settings = {
        defaultProvider = "anthropic";
        theme = theme.name;
        hideThinkingBlock = true;
        extensions = [ "-builtin:codemode" ];
        defaultTools = [
          "read"
          "edit"
          "write"
          "ls"
        ];
      };
    };

    home.file = {
      "${cfg.configDir}/extensions" = {
        source = root + /pi/extensions;
        recursive = true;
      };
      "${cfg.configDir}/themes/${theme.name}.json".text = builtins.toJSON theme;
      "${cfg.configDir}/mcp.json".text = builtins.toJSON { inherit (config.pi) mcpServers; };
    }
    // builtins.listToAttrs (
      map (skill: {
        name = "${cfg.configDir}/skills/${baseNameOf skill}";
        value = {
          source = skill;
          recursive = true;
        };
      }) config.pi.skills
    );
  };
}
