{ inputs, pkgs, ... }:
{
  home.packages = with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
    agent-browser
    antigravity-cli
    claude-code
    codex
    copilot-cli
    opencode
    openspec
    pi
  ];
}
