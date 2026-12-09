#!/usr/bin/env bash
# 不要なワークツリーを整理するための、読み取り専用の監査。すべての git ワークツリーを、
# サイズ、マージ状態、未コミットの作業、リモート/PR の状態、そこで最後に作業したチャットで分類し、
# おすすめのバケットを付けて、サイズの大きい順に表で出力する。何も削除しない。
# 削除は、これまでどおり、プレイブックの中で人間の承認を経るステップで行う。
#
# 使い方: worktree-audit.sh [-b|--base <ref>] [repo-path]
#   repo-path のデフォルトは現在のリポジトリ。
#   -b で、MERGED 列の判定に使う ref を指定する（例: origin/integration）。
#   指定しなければ、origin/HEAD、origin/main、origin/master の順に、最初にあるものを使う。
#   origin/HEAD はリモートのデフォルトブランチで、PR のマージ先と同じとは限らない。
#   違うときは -b を渡す。
set -u

base=""
while [ $# -gt 0 ]; do
	case "$1" in
	-b|--base) [ $# -ge 2 ] || { echo "error: $1 には ref が必要" >&2; exit 2; }; base="$2"; shift 2 ;;
	-h|--help) sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
	-*) echo "error: 不明なオプション: $1" >&2; exit 2 ;;
	*) break ;;
	esac
done

repo="${1:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[ -z "$repo" ] && { echo "git リポジトリの中ではない。リポジトリのパスを渡すこと" >&2; exit 1; }
cd "$repo" || exit 1
git rev-parse --git-dir >/dev/null 2>&1 || { echo "error: git リポジトリではない: $repo" >&2; exit 1; }

# メインのワークツリーは最初のエントリで、それ以外はすべて候補である。
main_wt=$(git worktree list --porcelain | awk '/^worktree /{print $2; exit}')

if [ -z "$base" ]; then
	for cand in "$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)" origin/main origin/master; do
		[ -n "$cand" ] && git rev-parse --verify --quiet "$cand^{commit}" >/dev/null && { base="$cand"; break; }
	done
	[ -z "$base" ] && { echo "error: ベースの ref がない（origin/HEAD、origin/main、origin/master のどれも存在しない）。-b <ref> を渡すこと" >&2; exit 1; }
	echo "warn: -b の指定なし。MERGED は $base に対してチェックする" >&2
fi

# マージのチェックはベースで決まる。fetch はベストエフォートで（最初のパスなら古くてもよい）、
# -b がまだ fetch していないブランチを指すこともあるので、チェックの前に実行する。
# refspec を明示しているので、単一ブランチのクローンでもベースが作られる。
case "$base" in
origin/*) git fetch origin "+refs/heads/${base#origin/}:refs/remotes/$base" --quiet 2>/dev/null \
	|| echo "warn: $base を fetch できなかった。MERGED 列は古い可能性がある" >&2 ;;
esac
git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 || { echo "error: ベースの ref が見つからない: $base" >&2; exit 1; }

# GNU coreutils（Linux、Homebrew の gnubin）は、`stat -f` をファイルシステムの状態、
# `date -r` をファイルとして読むので、stat と date のフラグを一度だけ選ぶ。
if stat -c %Y / >/dev/null 2>&1; then
	stat_fmt=(-c '%Y %n'); fmt_day() { date -d "@$1" '+%Y-%m-%d'; }
else
	stat_fmt=(-f '%m %N'); fmt_day() { date -r "$1" '+%Y-%m-%d'; }
fi

# ブランチごとの PR の状態。state を小文字にした [{number, state, head}] として一度だけ
# 取得する。Origin の CLI がこのリポジトリの PR を読めるなら Origin、そうでなければ gh を使う。
# どちらも読めなければ空になる。
prs=$(mktemp)
if command -v origin >/dev/null 2>&1 \
	&& raw=$(origin pr list --author "@me" --state all --limit 1000 \
		--json number,status,headRef 2>/dev/null); then
	printf '%s' "$raw" | jq '[.[] | {number, state: .status, head: .headRef}]' > "$prs" 2>/dev/null
elif raw=$(gh pr list --author "@me" --state all --limit 1000 \
	--json number,state,headRefName 2>/dev/null); then
	printf '%s' "$raw" | jq '[.[] | {number, state: (.state | ascii_downcase), head: .headRefName}]' > "$prs" 2>/dev/null
fi
[ -s "$prs" ] || echo "[]" > "$prs"

# Claude Code のトランスクリプトのディレクトリ: ~/.claude/projects/<slug>/。
# <slug> は絶対パスの英数字以外の文字をすべて "-" に変えたもの。
# 直下に <session>.jsonl、サブエージェントの分は <session>/subagents/ にある。
project_dir() {
	printf '%s' "$1" | perl -CSD -pe 's/[^A-Za-z0-9]/-/g' | sed "s#^#$HOME/.claude/projects/#"
}
transcripts=$(project_dir "$main_wt")
now=$(date +%s)

echo "# base: $base"
printf "SIZE\tAGE\tMERGED\tDIRTY\tREMOTE\tPR\tLAST_CHAT\tBUCKET\tWORKTREE\n"

git worktree list --porcelain | awk '/^worktree /{print $2}' | while read -r wt; do
	[ "$wt" = "$main_wt" ] && continue

	size=$(du -sh "$wt" 2>/dev/null | awk '{print $1}')
	head=$(git -C "$wt" rev-parse HEAD 2>/dev/null)
	head_ts=$(git -C "$wt" log -1 --format='%ct' HEAD 2>/dev/null || echo 0)
	age=$([ "$head_ts" -gt 0 ] 2>/dev/null && echo "$(( (now - head_ts) / 86400 ))d" || echo "?")

	# squash マージされたブランチはベースの祖先ではないので、PR の状態が本当の信号である。
	# merge-base が捕まえるのは、fast-forward/rebase のマージだけである。
	git merge-base --is-ancestor "$head" "$base" 2>/dev/null && merged=YES || merged=no

	# 本物の WIP（追跡対象の編集）と、使い捨ての未追跡のスクラッチを区別する。
	porcelain=$(git -C "$wt" status --porcelain 2>/dev/null)
	if [ -z "$porcelain" ]; then dirty=clean
	elif printf '%s\n' "$porcelain" | grep -qv '^??'; then
		dirty="wip:$(printf '%s\n' "$porcelain" | grep -cv '^??')"
	else dirty="scratch:$(printf '%s\n' "$porcelain" | grep -c '^??')"; fi

	branch=$(git -C "$wt" symbolic-ref --quiet --short HEAD 2>/dev/null || echo "")
	if [ -z "$branch" ]; then remote=detached
	elif git -C "$wt" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
		[ "$(git -C "$wt" rev-parse "origin/$branch" 2>/dev/null)" = "$head" ] \
			&& remote=pushed \
			|| remote="ahead$(git -C "$wt" rev-list --count "origin/$branch..HEAD" 2>/dev/null)"
	else remote=no-remote; fi

	pr=$([ -n "$branch" ] && jq -r --arg b "$branch" \
		'.[] | select(.head==$b) | "#\(.number)/\(.state)"' "$prs" 2>/dev/null | head -1)
	[ -z "$pr" ] && pr="-"

	# トランスクリプトがこのワークツリーで作業した最新のチャット。glint-482 が
	# glint-482-r37 に一致しないように、パスの後に "/" か引用符が続くものに一致させる。
	last="-"; last_ts=0
	# ワークツリーの中で始めたセッションは、ワークツリー自身のパスのフォルダに入る。
	dirs=()
	for d in "$transcripts" "$(project_dir "$wt")"; do [ -d "$d" ] && dirs+=("$d"); done
	if [ ${#dirs[@]} -gt 0 ]; then
		if command -v rg >/dev/null 2>&1; then search=(rg -l); else search=(grep -rlF); fi
		f=$("${search[@]}" -e "${wt}/" -e "${wt}\"" "${dirs[@]}" 2>/dev/null \
			| xargs stat "${stat_fmt[@]}" 2>/dev/null | sort -rn | head -1)
		if [ -n "$f" ]; then last_ts=$(echo "$f" | awk '{print $1}')
			last=$(fmt_day "$last_ts" 2>/dev/null); fi
	fi
	recent=$([ "$last_ts" -gt 0 ] 2>/dev/null && [ $(( (now - last_ts) / 86400 )) -le 4 ] && echo yes || echo no)

	case "$dirty" in wip:*) bucket=hold-wip ;; *)
		case "$pr" in */open|*/draft) bucket=hold-open-pr ;; *)
			if [ "$recent" = yes ]; then bucket=verify-recent-chat
			elif [ "$merged" = YES ] || [ "$pr" != "-" ]; then bucket=safe
			else bucket=review; fi ;;
		esac ;;
	esac

	printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
		"$size" "$age" "$merged" "$dirty" "$remote" "$pr" "$last" "$bucket" "$wt"
done | sort -t$'\t' -k1,1 -rh

rm -f "$prs"
