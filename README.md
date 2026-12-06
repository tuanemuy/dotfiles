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

AI 系の CLI（Claude Code、Codex、Antigravity CLI、Muse Code、opencode、OpenSpec、agent-browser）は Nix で入れず、各プロジェクトの公式のインストーラーで入れる。`setup.sh` のあとに実行する。

```sh
./tools/ai-tools/run.sh
```

## Update

`flake.lock` をコミットして、全マシンで同じ入力を使う。

- 更新するマシン（1 台）: `nix-up` で `flake.lock` を更新して switch し、動作を確かめて `flake.lock` をコミット・プッシュする
- ほかのマシン: `nix-sync` でリポジトリを pull して switch する。`flake.lock` は更新しない

AI 系の CLI は `flake.lock` に含まれず、マシンごとに更新する。Claude Code・Codex・Antigravity CLI・Muse Code は自動で更新される。ほかは `ai-tools` を再実行して更新する。
