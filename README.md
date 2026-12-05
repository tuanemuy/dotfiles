# dotfiles

## Requirements

- Nix ([Installation](https://zero-to-nix.com/start/install/))
- Home Manager using Nix ([Installation](https://nix-community.github.io/home-manager/index.xhtml#ch-installation))

## Usage

```sh
cd ~/github.com/tuanemuy
git clone git@github.com:tuanemuy/dotfiles.git
./setup.sh
```

AI CLIs (Claude Code, Codex, Antigravity CLI, opencode, OpenSpec, agent-browser) are installed outside Nix, with each project's own installer. Run this after `setup.sh`. Claude Code, Codex and Antigravity CLI then update themselves; run it again to update the others:

```sh
./tools/ai-tools/run.sh
```
