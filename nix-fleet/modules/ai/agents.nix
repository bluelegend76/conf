{ pkgs, ... }:
{
  home.packages = with pkgs; [
    claude-code        # Anthropic's official CLI (unfree)
    claude-agent-acp   # ACP adapter: lets agent-shell talk to Claude Code
    omp
  ];
}
