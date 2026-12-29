{
  config,
  inputs,
  pkgs,
  ...
}:
{
  enable = true;
  # リポジトリの mise.lock（lockfile_version 4）を読むには 2026.11.6 以上が要る。
  # stable（26.11）の mise は 2026.10 系なので unstable から取る。
  package = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mise;
  # activate の hook は対話シェルのプロンプトでしか走らず、Claude Code の Bash ツールや
  # tmux の非対話シェルではディレクトリを移っても版が切り替わらない。代わりに shims を
  # 全シェルの PATH に置く（zsh.nix の envExtra）。shims は実行時のディレクトリの
  # 設定を読み、設定の無い場所では PATH の次の候補（Nix の nodejs など）に落ちる。
  enableZshIntegration = false;
  globalConfig.settings = {
    # worktree を作るたびに mise trust を求められないようにする
    trusted_config_paths = [ "${config.home.homeDirectory}/github.com" ];
  };
}
