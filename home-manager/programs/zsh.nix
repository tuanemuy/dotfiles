{
  config,
  pkgs,
  gitDirectory,
  ...
}:
{
  enable = true;
  enableCompletion = true;
  autosuggestion.enable = true;
  defaultKeymap = "viins";
  shellAliases =
    let
      flakeDir = "${config.home.homeDirectory}/.config/home-manager";
    in
    {
      nix-switch = "nix run ${flakeDir}#switch && exec zsh";
      nix-update = "nix run ${flakeDir}#update";
      nix-up = "nix run ${flakeDir}#up && exec zsh";
      # flake.lock を更新せず、リポジトリの lock に追従する。lock の更新は 1 台で nix-up してコミットする。
      nix-sync = "git -C ${flakeDir} pull --ff-only && nix run ${flakeDir}#switch && exec zsh";
      # nix run 経由だと GC の前に nixpkgs の取得とビルドが走り、ディスクが満杯だと動かない。
      nix-clean = "${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isDarwin "sudo "}nix-collect-garbage -d && nix-store --optimise";
      ls = "eza --icons=auto";
      ll = "eza -lhmU --icons=auto --git";
      lt = "eza --icons=auto --tree -L";
      dark = "chth dark";
      light = "chth light";
      # direnv が dotenv したプロジェクトの ANTHROPIC_API_KEY を拾うと、
      # Claude Code が API キー認証と判定して Remote Control を拒否する。
      claude = "env -u ANTHROPIC_API_KEY claude";
    }
    // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
      tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
    };
  plugins = [
    {
      name = "zsh-abbr";
      src = "${pkgs.zsh-abbr}/share/zsh/zsh-abbr";
    }
    {
      name = "fast-syntax-highlighting";
      src = "${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting";
    }
  ];
  sessionVariables = {
    GIT_DIRECTORY = gitDirectory;
  };
  # .zshenv は非対話シェル（Claude Code の Bash ツール、tmux、git のフック）でも読まれる。
  # mise の shims をここで先頭に置き、どのシェルでもディレクトリの mise.toml の版を使う。
  # AI 系の CLI（tools/ai-tools/run.sh で入れる）の置き場所も、非対話シェルから使えるようここで足す。
  envExtra = ''
    typeset -U path
    path=("$HOME/.local/share/mise/shims" $path "$HOME/.local/bin" "$HOME/.opencode/bin" "$HOME/.npm_global/bin")
  '';
  initContent = pkgs.lib.mkMerge [
    (pkgs.lib.mkBefore ''
      ${import ../workarounds/starship.nix}
    '')
    (pkgs.lib.mkAfter ''
      export LANG=ja_JP.UTF-8
      export GIT_DIRECTORY=${gitDirectory}
      export PATH="$PATH:/Applications/WezTerm.app/Contents/MacOS"
      export PATH="$PATH:/Applications/Ghostty.app/Contents/MacOS"
      bindkey '^y' autosuggest-accept
      function fzf-or-complete() {
        if [[ "$LBUFFER" =~ '\*\*$' ]]; then
          zle fzf-completion
        else
          zle expand-or-complete
        fi
      }
      zle -N fzf-or-complete
      bindkey '^I' fzf-or-complete
      abbr -S -q tn="tmux new -s"
      abbr -S -q ta="tmux a -t"
      abbr -S -q tl="tmux ls"
      abbr -S -q tk="tmux kill-session -t"
      abbr -S -q cld="claude --dangerously-skip-permissions"
      abbr -S -q clw="claude --worktree"
      abbr -S -q cldw="claude --dangerously-skip-permissions --worktree"
      abbr -S -q codexd="codex --dangerously-bypass-approvals-and-sandbox"
      abbr -S -q authrestart="sudo fdesetup authrestart"
      test -e "$HOME"/.wezterm_shell_integration.zsh && source "$HOME"/.wezterm_shell_integration.zsh
      test -e /Applications/Ghostty.app/Contents/Resources/ghostty/shell-integration/zsh/ghostty-integration && source /Applications/Ghostty.app/Contents/Resources/ghostty/shell-integration/zsh/ghostty-integration
      function note() {
        id=$(date +%Y%m%d%H%M)
        title=$1
        if [ -z "$title" ]; then
            title="Note"
        fi
        nvim "$id"_"$title".md
      }
      THEME_STATE_FILE="''${XDG_STATE_HOME:-$HOME/.local/state}/change-theme/current"
      function load-theme-state() {
        CURRENT_THEME="light"
        CURRENT_THEME_NAME="gruvbox-light"
        [ -f "$THEME_STATE_FILE" ] && source "$THEME_STATE_FILE"
        export CURRENT_THEME CURRENT_THEME_NAME
        if [ "$CURRENT_THEME" = "light" ]; then export BAT_THEME="gruvbox-light"; else export BAT_THEME="gruvbox-dark"; fi
      }
      eval "$(git wt --init zsh)"
      # Without a name, a throwaway one is generated, as `claude --worktree` does.
      function wtn() {
        git wt "''${1:-$(date +%m%d)-$(openssl rand -hex 2)}"
      }
      function wtclean() {
        $GIT_DIRECTORY/dotfiles/tools/worktree-status/run.sh "$@"
      }
      function clrc() {
        CLRC_NAME=clrc $GIT_DIRECTORY/dotfiles/tools/remote-control/run.sh "$@"
      }
      function ai-tools() {
        $GIT_DIRECTORY/dotfiles/tools/ai-tools/run.sh "$@"
      }
      function shiploop() {
        $GIT_DIRECTORY/dotfiles/tools/issue-ship-loop/run.sh "$@"
      }
      function chth() {
        $GIT_DIRECTORY/dotfiles/tools/change-theme/run.sh $1 >/dev/null || return
        load-theme-state
        if [ "$2" != "--silent" ]; then
          echo "Switched to $CURRENT_THEME_NAME theme"
        fi
      }
      # Restore the last explicitly chosen theme (never inferred from macOS appearance)
      load-theme-state
    '')
  ];
}
