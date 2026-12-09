### Opening a PR（PR を開く）

ほかのすべてのプレイブックの最後に呼び出す。

trunk から切った git ワークツリーで作業し、無関係な仕事を混ぜない。1 つずつランドできる小さなコミットにリベースする。コミットの前に、diff に `cursor-team-kit` の `/deslop` をかける。

タイトル: `type(scope): subject`。変更の中心に実際のシンボルがあるなら、その名前を入れる。本文: 1 分で読める 40 行未満のブリーフィングにする。次の `##` 見出しをこの順番で使い、空のものは落とす: `## Why`、`## What changed`、`## Scope`、`## Tradeoffs`（却下した代替案のうち、書いておかないとレビュアーが尋ねそうなものだけ）、`## Blast Radius`、`## Verification`。

フォローアップは、ベースブランチを指定して積む。PR は、実行環境の PR ツールを使い、`draft: false` でレビューできる状態にして開く。ツールがなければ `--draft` なしの `gh pr create` を使い、Origin の CLI がリポジトリを解決できるときは `origin pr create --status open` を使う。PR を開いても、babysit は始まらない。
