#!/bin/bash
# Claude Code のクラウド環境（claude.ai/code）のセットアップスクリプト。
# 環境設定の Setup script にこのファイルの中身を貼る。このファイルが正本。
#
# 環境設定に合わせて入れるもの:
# - 許可するドメイン: mise.jdx.dev（インストーラーと mise 本体の取得元）
# - 環境変数: MISE_TRUSTED_CONFIG_PATHS=/（セッション中に作った worktree の mise.toml も信頼する）
#
# リポジトリ名に依存しないので、どのリポジトリでも使う環境に置ける。
# カレントディレクトリ直下のリポジトリのうち、mise の設定があるものに処理系と依存を入れる。
# 結果は環境のキャッシュ（ファイルシステムのスナップショット）に残り、以降のセッションは
# セットアップを飛ばして始まる。スクリプトを変えるか約 7 日でキャッシュが作り直される。
#
# shims は ~/.local/bin にリンクして PATH に載せる。リンクはこの時点で入っていたツールの分だけで、
# 後から mise.toml に足したツールはキャッシュが作り直されるまでリンクが無い。
# リポジトリの外では版が決まらないので、node はイメージの Node 22 に落ち、agent-browser はエラーになる。
#
# maku-ja/skills を clone し、スキルを 1 つずつ ~/.claude/skills にリンクする。クラウドセッションは
# ローカルの ~/.claude/skills を読まないため。コマンドはローカルと同じ /spec の形になる。
# 版はキャッシュを作った時点のもので、新しい版を入れるにはこのファイルを変えてキャッシュを作り直す。

set -euo pipefail
curl -fsSL https://mise.jdx.dev/install.sh | MISE_INSTALL_PATH=/usr/local/bin/mise sh
export MISE_TRUSTED_CONFIG_PATHS=/
shims="$HOME/.local/share/mise/shims"

shopt -s nullglob
for dir in */; do
  dir=${dir%/}
  [ -e "$dir/mise.toml" ] || [ -e "$dir/.mise.toml" ] || [ -e "$dir/.tool-versions" ] || continue
  echo "setup: $dir"
  # ( … ) || … の中では set -e が効かないため、&& でつないで途中の失敗を拾う。
  # 1 つのリポジトリの失敗でセッションの起動を止めない。
  (
    cd "$dir" &&
    mise trust &&
    if [ -f mise.lock ]; then mise install --locked; else mise install; fi &&
    if   [ -f pnpm-lock.yaml ];    then mise exec -- pnpm install --frozen-lockfile
    elif [ -f package-lock.json ]; then mise exec -- npm ci
    fi
  ) || echo "setup: $dir failed" >&2
done

mkdir -p "$HOME/.local/bin"
for s in "$shims"/*; do ln -sf "$s" "$HOME/.local/bin/"; done

# 失敗してもセッションの起動は止めない。
maku_ja="$HOME/.local/share/maku-ja-skills"
if [ -d "$maku_ja/.git" ] || git clone --depth 1 https://github.com/maku-ja/skills.git "$maku_ja"; then
  mkdir -p "$HOME/.claude/skills"
  for skill in "$maku_ja"/skills/*/; do
    skill=${skill%/}
    ln -sfn "$skill" "$HOME/.claude/skills/$(basename "$skill")"
  done
else
  echo "setup: maku-ja skills failed" >&2
fi
