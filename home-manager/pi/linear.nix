{ root, ... }:
let
  skills = root + /pi/skills;
in
{
  pi = {
    skills = [
      (skills + "/plan-linear-issue")
      (skills + "/plan-to-linear-issues")
    ];

    mcpServers.linear = {
      url = "https://mcp.linear.app/mcp";
      description = "Linear issues, projects, teams and workflow statuses";
      exposure = "deferred";
    };
  };
}
