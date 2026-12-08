{
  inputs,
  config,
  lib,
  pkgs,
  gitDirectory,
  ...
}:
let
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
  biomeConfigHome =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support"
    else
      config.xdg.configHome;
  # Uploading attachments to PRs and issues requires gh 2.99.0 or later.
  unstable = import inputs.nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
  };
in
{
  home.stateVersion = "24.11";

  home.packages =
    with pkgs;
    [
      bitwarden-cli
      deno
      eza
      fd
      ffmpeg
      imagemagick
      pm2
      python314
      ripgrep
      nodejs_24
      uv
    ]
    ++ [
      (pkgs.callPackage ./packages/git-wt.nix { })
      (pkgs.callPackage ./packages/rinkaku.nix { })
      unstable.gh
    ]
    ++ lib.optionals stdenv.isDarwin [
      cocoapods
    ];

  imports = [
    ./containers.nix
  ];

  home.file = {
    ".npmrc".text = ''
      prefix=~/.npm_global
    '';
    ".config/nvim".source = mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/nvim";
    ".config/starship.toml".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/starship.toml";
    ".wezterm.lua".source = mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/wezterm.lua";
    ".config/ghostty/config".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/ghostty.config";
    ".config/.markdownlint-cli2.jsonc".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/markdownlint-cli2.jsonc";
    # Biome resolves VCS settings relative to the configuration directory.
    "${biomeConfigHome}/biome/biome.json".text = builtins.toJSON (
      builtins.removeAttrs (builtins.fromJSON (builtins.readFile ../biome.json)) [ "vcs" ]
      // { "$schema" = unstable.biome.jsonschema; }
    );
    ".claude/settings.json".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/claude/settings.json";
    ".claude/statusline-command.sh".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/claude/statusline-command.sh";
    ".claude/worktree-setup.sh".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/claude/worktree-setup.sh";
    ".claude/archive-hook.sh".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/claude/archive-hook.sh";
    ".claude/archive-run.sh".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/claude/archive-run.sh";
    ".codex/config.toml".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/codex/config.toml";
    ".aerospace.toml".source = mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/aerospace.toml";
    ".agent-browser/config.json".source =
      mkOutOfStoreSymlink "${gitDirectory}/dotfiles/config/agent-browser.json";
  };

  # Skills come from two checkouts: maku-ja/skills, cloned to
  # ~/github.com/maku-ja/skills, and this repository's own agents/skills.
  # Link each skill folder on its own, so the agents' skill folders stay real
  # folders that other tools can also write to.
  # Claude Code reads ~/.claude/skills; Codex and Gemini CLI read ~/.agents/skills;
  # Antigravity reads ~/.gemini/config/skills.
  # Skills that other tools install as real folders in ~/.agents/skills, such as
  # Orca's orca-cli, are linked into the other two folders as well.
  home.activation.linkAgentSkills = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    for target in "$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.gemini/config/skills"; do
      if [ -L "$target" ]; then
        run rm "$target"
      fi
      run mkdir -p "$target"
      for link in "$target"/*; do
        if [ -L "$link" ] && [ ! -e "$link" ]; then
          run rm "$link"
        fi
      done
      for source in "${config.home.homeDirectory}/github.com/maku-ja/skills/skills" "${gitDirectory}/dotfiles/agents/skills"; do
        if [ ! -d "$source" ]; then
          warnEcho "$source is missing; its skills are not linked"
          continue
        fi
        for skill in "$source"/*/; do
          skill=''${skill%/}
          [ -f "$skill/SKILL.md" ] || continue
          link="$target/$(basename "$skill")"
          if [ -e "$link" ] && [ ! -L "$link" ]; then
            warnEcho "$link is not a symlink; leaving it alone"
            continue
          fi
          run ln -sfn "$skill" "$link"
        done
      done
    done
    for skill in "$HOME/.agents/skills"/*/; do
      skill=''${skill%/}
      [ -L "$skill" ] && continue
      [ -f "$skill/SKILL.md" ] || continue
      for target in "$HOME/.claude/skills" "$HOME/.gemini/config/skills"; do
        link="$target/$(basename "$skill")"
        if [ -e "$link" ] && [ ! -L "$link" ]; then
          warnEcho "$link is not a symlink; leaving it alone"
          continue
        fi
        run ln -sfn "$skill" "$link"
      done
    done
  '';

  home.sessionVariables = {
  };

  programs =
    pkgs.lib.genAttrs
      [
        "home-manager"
        "bat"
        "bottom"
        "direnv"
        "fzf"
        "git"
        "lazygit"
        "mise"
        "neovim"
        "tmux"
        "starship"
        "vim"
        "zsh"
        "zoxide"
      ]
      (
        program:
        import ./programs/${program}.nix {
          inherit inputs;
          inherit config;
          inherit pkgs;
          inherit gitDirectory;
        }
      );
}
