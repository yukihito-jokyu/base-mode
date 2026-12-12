---
name: base-init
description: base がロールごとにどのモデルを、どの推論予算で使うか、外部 CLI（agy、codex）の席が尽きたときの下がり方、レビューを並行と順々のどちらで進めるかを設定する。使えるモデルを検出し、スキルのデフォルトを上書きする常時適用のルールを書く。/base-init、「pstack のモデルを設定して」「base のモデルを設定して」「pstack の予算」、または base のモデルの選択を変えるときに使う。
---

# base のセットアップ

ロールごとに base のモデルを決める常時適用のルール `~/.claude/rules/base-models.md` を書く。

## ステップ

### 1. 使えるモデルを検出する

このセッションの `Agent` ツールのスキーマにある `model` の値（`opus`、`sonnet`、`haiku`、`fable` など）を列挙し、それぞれに `effort` の値（`low`、`medium`、`high`、`xhigh` など）のどれかを付ける。これを信頼できる情報源とする。実在のモデルは、`opus xhigh` のように `<model> <effort>` と書く。推論レベルが最後のトークンになるので、ステップ 3 の予算の手順は書かれているとおりに使える。1 つも検出できなければ、使える値を貼り付けてもらう。使えると確かめていない実在のモデルを書いてはならない。エイリアスの `inherit-parent` と `auto` は、検出される値ではないが、常に有効である。

続いて、Antigravity CLI（`agy`）があり、ログインしていれば（`agy login --status` が 0 を返せば）、`agy models` の各行の最初の列（`gemini-4-neon-xhigh` など）を、`agy gemini-4-neon-xhigh` のように `agy <モデル ID>` と書いて検出済みに加える。推論レベルは、モデル ID の最後のトークン（`-` で区切った最後）である。推論レベルで終わらない ID（`gemini-pro-orchestrator` など）は加えない。`agy` がなければ、agy の値は検出されないものとして扱い、そのことを伝える。

同じように、Codex CLI（`codex`）があり、`codex login status` が成功すれば、`codex debug models` の JSON の `models` から `visibility` が `list` のものを選び、その `slug` と、`supported_reasoning_levels` の各レベルのうち `xhigh` 以下のものを組み合わせて、`codex gpt-6.2-sol high` のように `codex <モデル> <レベル>` と書いて検出済みに加える。`codex` がなければ、codex の値は検出されないものとして扱い、そのことを伝える。

### 2. 現在の状態を読み込む

ロールとモデルのデフォルトの対応は、下のステップ 5 に示すルールのとおりである。`~/.claude/rules/base-models.md` がすでにあれば読み、その `# budget` の行、ロールの値、`fallback` の行、`interrogate mode` の行を現在の選択として扱う。なく、古い名前の `~/.claude/rules/pstack-models.md` があれば、そちらを読む（ステップ 5 で `base-models.md` に書き、古いファイルを消す）。どちらもなければ、デフォルトから始める。`hardest tasks`、`architect runners`、`reflect tooling`、`why investigators` のように、ステップ 5 にないロールの行は、廃止されたロールのものなので落とす。

値に Cursor のスラッグが残っていれば、`<model> <effort>` に読み替える。`claude-<family>-<version>-<effort>[-fast]` は `<family> <effort>` にし（`-fast` は落とす。例: `claude-opus-5-5-xhigh-fast` は `opus xhigh`、`claude-fable-5-2-high` は `fable high`）、`gemini-*` のスラッグは、`agy <スラッグ>` が検出済みならそれに、そうでなければ `inherit-parent` にする。ほかの Claude 以外のスラッグは `inherit-parent` にする。どのエントリを読み替えたかをユーザーに伝える。

`# defaults: 5` の行がなく `# defaults: 4` の行があるルールでは、codex の席と、`fallback` と `interrogate mode` の行がまだない。ステップ 3 の前に、パネルのロールのリストが古いデフォルトの形のままなら、codex のエントリを足す。古いデフォルトの形とは、順序を問わず、`interrogate reviewers` では `fable`、`opus`、`agy gemini-4-neon` のエントリ 1 つずつ、`arena cross-judge pool` では `opus`、`agy gemini-4-neon` のエントリ 1 つずつ、でできていることを言う。`interrogate reviewers` には最後に `codex gpt-6.2-sol high` を、`arena cross-judge pool` には `opus` のエントリの次に `codex gpt-6.2-sol high` を入れる。推論レベルはステップ 3 で予算に合わせる。`fallback` と `interrogate mode` の行は、ステップ 5 のデフォルトから始める。それ以外の値はそのまま残し、どの値を足したかを伝える。

`# defaults: 4` の行も `# defaults: 5` の行もなく `# defaults: 3` の行があるルールでは、パネルの 3 つ目の席のデフォルトが `inherit-parent` だった。ステップ 3 の前に、パネルのロールのリストが古いデフォルトの形のままなら、その `inherit-parent` を `agy gemini-4-neon-xhigh` に置き換える。古いデフォルトの形とは、順序を問わず、`arena runners` と `interrogate reviewers` では `fable`、`opus`、`inherit-parent` のエントリ 1 つずつ、`arena cross-judge pool` では `opus`、`inherit-parent` のエントリ 1 つずつ、でできていることを言う。推論レベルはステップ 3 で予算に合わせる。それ以外の値はそのまま残し、どの値を置き換えたかを伝える。続けて、上の `# defaults: 4` のルールと同じように codex のエントリと行を足す。

`# defaults: 3`、`# defaults: 4`、`# defaults: 5` のどの行もないルールは、さらに前のセットアップで書かれたものである。そのセットアップではすべてのロールに行を書いていたので、値の一部は、ユーザーの選択ではなく古いデフォルトである。ステップ 3 の前に、次の値を置き換える。

- `arena cross-judge pool` のリストが、`fable`、`opus`、`inherit-parent` のエントリ 1 つずつだけでできているなら、順序を問わず、ステップ 5 にあるこのロールのリストに置き換える。Fable と Opus は同じベンダーなので、Fable のエントリが審査できる場面では、必ず Opus のエントリも審査できたからである。
- `# budget: unlimited` の行は `large` に置き換える。`xhigh` を超えて動くロールはないからである。

それ以外の値は、すべてユーザーが選んだものなので、そのまま残す。すべての `inherit-parent` と `auto` も同じである。どの値を置き換えたかをユーザーに伝える。

### 3. 予算、対応付け、確認

**(a) 予算を尋ねる。** 自由記述ではなく、できるだけ `AskUserQuestion` を使う（`-p` モードにはないので、そのときはプレーンテキストで尋ねる）。次の 3 つの選択肢を、このラベルのとおりに示す。ルールに現在の予算が記録されていれば、それも伝える。ルールがなければ、`large` がスキルのデフォルトと同じだと伝える。

- `large — xhigh の推論`
- `medium — high の推論`
- `small — medium の推論`

**(b) 適用する。** スキルのデフォルトから作業用の表を作る。再実行の場合は、ユーザーがファミリー、リスト、エイリアス（`inherit-parent`、`auto`）を変えたロールを、そのまま保つ。ファミリーの定義は **arena** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/arena/SKILL.md`）のフェーズ A に従うので、Fable は独立したファミリーになる。どのロールにも、目標の推論レベルがある。デフォルトの推論レベルを、予算に応じて動かしたものである。`xhigh` > `high` > `medium` > `low` の段階で、`large` ならそのまま、`medium` なら 1 段、`small` なら 2 段下げる。`xhigh` を超えて動くロールはなく、一番下に達したら、それより下げない。ほとんどのデフォルトは `xhigh` で、予算のラベルには、それがどのレベルになるかが書いてある。パネルのエントリも含め、ロールにある実在のモデルはすべて、推論レベルのトークン（最後のトークン）をそのロールの目標に書き換える。書き換えた結果が検出済みの組み合わせになければ、同じファミリーの検出済みの組み合わせのうち、目標以下で最も推論レベルの高いものを使う。それもなければ、そのロールに「選択が必要」と印を付ける。`inherit-parent` と `auto` は変えない。したがって、`medium` では `opus xhigh` が `opus high` に、`opus high` が `opus medium` に変わる。`small` では、それぞれ `opus medium` と `opus low` になる。`agy` と `codex` の値でも、最後のトークンを推論レベルとして同じように書き換え、ファミリーは推論レベルを除いたものとする。`fallback` の行のエントリは推論レベルを持たないので、書き換えない。パネルのロールにある `agy gemini-4-neon-*` のエントリには専用の目標があり、`xhigh` を予算に応じて動かしたものとする。したがって、`large` では `agy gemini-4-neon-xhigh`、`medium` では `agy gemini-4-neon-high`、`small` では `agy gemini-4-neon-medium` と書く。

**(c) ロールを見せて確認する。** すべてのロールをモデルとともに見せ、検出されなかった実在のモデルには「選択が必要」と印を付ける。ステップ 2 で落とした行も、すべて挙げる。このまま受け入れるか、特定のロールを変えるかを尋ねる。選択肢には、`xhigh` 以下の検出済みモデルに加え、`inherit-parent` と `auto` も示す（どちらも、そのロールを親チャットのモデルで動かすという意味である）。自由記述ではなく、できるだけ `AskUserQuestion` を使う。パネルのロール（arena runners、interrogate reviewers）の値はリストで、エイリアスも含めて、エントリ 1 つにつきサブエージェントが 1 つ動く。つまり、リストの長さがそのままサブエージェントの数になる。`arena cross-judge pool` もリストだが、Arena が動かす審査員は 1 人である。親とは別のベンダーの値だけをリストの順に試すので、使いたい順に並べる。Fable とほかの Claude モデル、`agy claude-*` は、同じベンダーとみなす。`agy gemini-*`（Google）と `codex`（OpenAI）は別ベンダーである。別ベンダーの値がなければ、Arena は最初の値を使い、そのことを伝える。

ロールと一緒に、次の 2 つの行も見せて確認する。

- `fallback`: `agy` と `codex` の席が使えないとき（クォータ切れ、ログインしていない、エラー）に下がる順番（**base-mode** スキルの「外部 CLI の席」）。エントリは推論レベルを除いた `agy <モデル>`、`codex <モデル>`、または最後の `claude-code`（親チャットのモデル）で、検出済みのファミリーだけを書ける。最後は必ず `claude-code` にする。
- `interrogate mode`: `parallel`（`interrogate reviewers` を一斉に動かす）か `sequential`（リストの順に 1 人ずつ動かし、検証済みの指摘がなければそこで止める。指摘があれば直して次へ進む）。`sequential` では、リストの順番がそのまま動かす順番になるので、安いモデルを先に並べると節約になると伝える。`inherit-parent` と `auto` の値が審査に使われることはない。`swarm workers` は、レースや比較でアームごとに別のモデルを割り当てる場合を除き、全ワーカーのデフォルトのモデルになる。

### 4. 検証する

書き込む実在のモデルは、すべて検出済みで、`xhigh` 以下でなければならない。`fallback` のエントリは、そのファミリーが検出済みで、最後が `claude-code` でなければならない。`interrogate mode` は `parallel` か `sequential` でなければならない。`inherit-parent` と `auto` は常に合格とする。選ばれた実在のモデルが使えなければ、止まってもう一度尋ねる。

### 5. ルールを書く

`~/.claude/rules/base-models.md` を、frontmatter なしで書く。コメント行、`# defaults: 5` の行、選ばれたラベルとその推論レベルを示す `# budget` の行、`fallback` の行、ロールごとに 1 行、`interrogate mode` の行、の順に並べる。古い `~/.claude/rules/pstack-models.md` があれば、書いた後に消し、そのことを伝える（両方あると、同じロールの行が 2 回読み込まれる）。Claude Code は新しいセッションのたびに `~/.claude/rules/` の `.md` ファイルをすべて読み込むので、ここに書けば常に適用される。ロールの行を `CLAUDE.md` や `AGENTS.md` に入れてはならない。ロールのラベルは、base-mode で使っているものと同じにする。何度実行しても同じ結果になるように、ファイル全体を上書きする。形は次のとおり。

```
# base のモデル設定。ロールごとに 1 行。行を削除すると、スキルのデフォルトに戻る。
# 値が `inherit-parent` または `auto` の場合: そのロールは親チャットのモデルで動く（Agent の `model` を省略し、`general-purpose` を起動する）。パネルのリストにあるエイリアスも、展開する数に含める。
# 値が `agy <モデル ID>` または `codex <モデル> <レベル>` の場合: その席は `agy -p` または `codex exec` で動く。使えなければ `fallback` の順に下がる（base-mode の「外部 CLI の席」）。
# interrogate mode: parallel は一斉に、sequential はリストの順に 1 人ずつ動かし、指摘がなければそこで止める。
# defaults: 5
# budget: large (xhigh)
fallback: agy gemini-4-neon, agy claude-opus-5-5, codex gpt-6.2-sol, claude-code
feature, refactoring: opus xhigh
bug-fix: opus xhigh
perf-issue: opus xhigh
hillclimb: opus xhigh
judgment and prose: opus xhigh
arena runners: fable high, opus high, agy gemini-4-neon-xhigh
arena cross-judge pool: opus high, codex gpt-6.2-sol high, agy gemini-4-neon-xhigh
swarm workers: opus high
interrogate reviewers: fable high, opus high, agy gemini-4-neon-xhigh, codex gpt-6.2-sol high
interrogate mode: parallel
```

### 6. 確認する

ルールを書いたことと、新しいセッションから適用されることをユーザーに伝える。このスキルを再実行すれば、ルールを更新できる。

### 7. 検証スキルを提案する（任意）

本物のアプリを操作して動作を証明する手段（`verify-*` スキル、または既存のハーネス）がプロジェクトにあるかを確かめる。なければ、一度だけ提案する。「このプロジェクト専用の検証スキルを作りますか？ エージェントがユーザーと同じようにアプリを操作して、変更が動くことを証明できるようになります。/create-verification-skill で生成できます。」はいなら、`${CLAUDE_PLUGIN_ROOT}/skills/create-verification-skill/SKILL.md` を `Read` して従う（このスキルは `disable-model-invocation: true` なので、`Skill` ツールからは呼べない）。いいえなら、押し付けずに先へ進む。

### 8. 形式検証スキルを提案する（任意）

プロジェクトにすでに形式検証スキル（モデル検査器、証明などの検証器をコードに対して動かすプロジェクトのスキル）があるかを確かめる。なければ、一度だけ提案する。「形式検証スキルを作りますか？ コードの重要な性質が、テストの届くケースだけでなく、範囲内のあらゆるケースで成り立つことを、エージェントが証明できるようになります。/create-formal-verification-skill で生成できます。」はいなら、`${CLAUDE_PLUGIN_ROOT}/skills/create-formal-verification-skill/SKILL.md` を `Read` して従う（このスキルは `disable-model-invocation: true` なので、`Skill` ツールからは呼べない）。いいえなら、押し付けずに先へ進む。
