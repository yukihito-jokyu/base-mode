#!/usr/bin/env bash
# show-me-your-work の意思決定ログ（TSV）に、整った形の行を 1 つ追記する。
# 使い方: log.sh <logfile> <phase> <decision> <why> <evidence> <result>
set -euo pipefail

if [ "$#" -ne 6 ]; then
	printf '使い方: log.sh <logfile> <phase> <decision> <why> <evidence> <result>\n' >&2
	exit 1
fi

logfile="$1"
shift

logdir="$(dirname "$logfile")"
if [ -n "$logdir" ] && [ "$logdir" != "." ] && [ ! -d "$logdir" ]; then
	mkdir -p "$logdir"
fi

# ここでは `>>` だけを使い、`>` は使わない。ネットワークマウントでは、存在するログでも
# このテストが失敗することがある。その場合の代償は、行の消失ではなく余分なヘッダー 1 行で済む。
if [ ! -s "$logfile" ]; then
	printf 'ts\tphase\tdecision\twhy\tevidence\tresult\n' >> "$logfile"
fi

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
# セルが 1 行に収まるようにタブ/改行/CR を取り除き、先頭の文字を表計算ソフトが
# 数式として解釈するセル（=、+、-、@）には、単一引用符を前に付ける。
# このスキルは、このログが表計算ソフトで読まれることを想定している。そのため、
# 攻撃者が制御できる証拠（PR の題、ファイル名、生成されたテキスト）が、
# レビュアーがファイルを開いたときに、数式の実行になってはならない。
clean() {
	local v
	v=$(printf '%s' "$1" | tr '\t\n\r' '   ')
	case "$v" in
		=*|+*|-*|@*) printf "'%s" "$v" ;;
		*) printf '%s' "$v" ;;
	esac
}
printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
	"$ts" "$(clean "$1")" "$(clean "$2")" "$(clean "$3")" "$(clean "$4")" "$(clean "$5")" \
	>> "$logfile"
