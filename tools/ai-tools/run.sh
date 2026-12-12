#!/usr/bin/env bash
# Install the AI CLIs the way each project recommends, instead of through Nix, so new
# releases arrive without waiting for a flake update.
#
# Running it again updates opencode, OpenSpec, agent-browser and cua-driver. Claude
# Code, Codex, Antigravity CLI and Muse Code update themselves in the background; for
# them a rerun is harmless.
#
# Uninstall Homebrew, npm or bun copies of these tools first: when the Codex installer
# finds one, it keeps it and adds a PATH block to ~/.zprofile.
#
# home-manager/programs/zsh.nix puts the install directories on PATH. This script puts
# them on PATH as well, so it also works from a shell started before that setting took
# effect, and so the installers find nothing to fix in the shell profiles.
#
# Usage:
#   run.sh            Install or update every tool
#   run.sh <tool>...  Only the named tools (claude codex agy muse opencode openspec agent-browser
#                     cua-driver)

set -uo pipefail

export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$HOME/.npm_global/bin:$PATH"

all=(claude codex agy muse opencode openspec agent-browser cua-driver)

install_tool() {
  case "$1" in
    claude) curl -fsSL https://claude.ai/install.sh | bash ;;
    codex) curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh ;;
    agy) curl -fsSL https://antigravity.google/cli/install.sh | bash ;;
    muse) curl -fsSL https://dev.meta.ai/install.sh | MUSE_NO_MODIFY_PATH=1 bash ;;
    opencode) curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path ;;
    openspec) curl -fsSL https://openspec.dev/cli/install.sh | sh ;;
    agent-browser) npm install -g agent-browser && agent-browser install ;;
    cua-driver)
      # Agents are connected by hand, so keep the installer out of their configs.
      curl -fsSL https://cua.ai/driver/install.sh |
        CUA_TELEMETRY_ENABLED=false CUA_DRIVER_NO_MODIFY_PATH=1 \
          CUA_DRIVER_NO_CONNECT=1 CUA_DRIVER_NO_TEST=1 bash &&
        cua-driver telemetry disable
      ;;
    *)
      echo "Unknown tool: $1 (choose from: ${all[*]})" >&2
      return 1
      ;;
  esac
}

tools=("$@")
[ ${#tools[@]} -eq 0 ] && tools=("${all[@]}")

failed=()
for tool in "${tools[@]}"; do
  echo "==> $tool"
  install_tool "$tool" || failed+=("$tool")
  echo
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "Failed: ${failed[*]}" >&2
  exit 1
fi
echo "Done: ${tools[*]}"
