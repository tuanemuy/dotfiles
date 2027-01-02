{
  config,
  inputs,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;

  # リポジトリの mise.toml が求める 2026.12.0 以上が nixpkgs にまだ無いので、macOS では
  # 公式のバイナリを使う。2026.12.2 より前は、署名を確かめるサーバー（TLS 1.3 のみ）にも
  # つながらない。unstable の mise が 2026.12.2 以上になったら、Linux と同じ指定に戻す。
  # hash は公式の SHASUMS256.txt の値。
  officialMise = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "mise";
    version = "2026.12.23";
    src = pkgs.fetchurl {
      url = "https://github.com/jdx/mise/releases/download/v${finalAttrs.version}/mise-v${finalAttrs.version}-macos-arm64.tar.gz";
      hash = "sha256-XINcDz5XBQgZgatOYOtTp9/poWyStj8xCa81wQtUzK8=";
    };
    nativeBuildInputs = [ pkgs.installShellFiles ];
    # strip するとバイナリの署名が壊れる
    dontStrip = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 bin/mise $out/bin/mise
      installManPage man/man1/mise.1
      # 更新は Nix で行う
      install -d $out/lib/mise
      touch $out/lib/mise/.disable-self-update
      export HOME=$TMPDIR
      installShellCompletion --cmd mise \
        --bash <($out/bin/mise completion bash) \
        --fish <($out/bin/mise completion fish) \
        --zsh <($out/bin/mise completion zsh)
      runHook postInstall
    '';
    meta = {
      mainProgram = "mise";
      platforms = [ "aarch64-darwin" ];
    };
  });
in
{
  enable = true;
  # リポジトリの mise.lock（lockfile_version 4）を読むには 2026.11.6 以上が要る。
  # stable（26.11）の mise は 2026.10 系なので unstable から取る。
  package =
    if system == "aarch64-darwin" then
      officialMise
    else
      inputs.nixpkgs-unstable.legacyPackages.${system}.mise;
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
