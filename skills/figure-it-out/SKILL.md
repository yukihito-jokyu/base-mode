---
name: figure-it-out
description: "もっと狭いプレイブックが合わないときに、監査できるプレイブックを設計する。大規模な移行、野心的で複数の部分からなる変更、人間が席を外している間に進めて後でレビューする仕事が対象。厳格さをタスクに合わせ、仮説のループを回し、決定をログに残す。/figure-it-out または「なんとかして」に使う。"
disable-model-invocation: true
---

# Figure it out

タスクに合うプレイブックがないときは、プレイブックを設計する。コードより先に作る成果物は、ワークフローそのものである。厳格さをタスクに合わせ、科学的に進め、席を外していた人間が後から監査できる意思決定の記録を残す、一連のフェーズを組み立てる。

## 始める

todo リスト（セッションに `TodoWrite` があればそれを使い、なければ返信の中にリストを書いてフェーズごとに更新する）を作り、最初の項目を「**base-mode** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/base-mode/SKILL.md`）の原則の節を読む」にする。その後に、下のフェーズを todo として加える。

## フェーズ A: 枠組み

まず根拠を固め、それから確定する。次を言えるようになるまで、実行を始めない。

- 完了の定義。合否を確かめられる述語として書く（**prove-it-works** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-prove-it-works/SKILL.md`））。
- 数字で表した範囲。大まかな単位数と労力、根拠を固めるうちに見つかった妨げ。
- 厳格さのレベル。迷ったら高めにする。後戻りできない決定や影響範囲の大きいものは厳格に、元に戻せて失うものの少ないステップは緩めにする。厳格さとは、ゲートと成果物のことであって、「もっと頑張る」ことではない。

長い実行に入る前に、枠組みとトレードオフを示す。元に戻せる仕事は進めてよいが（**never-block-on-the-human** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-never-block-on-the-human/SKILL.md`））、何時間もかかる実行なら、チェックポイントを 1 つ置く価値がある。

## フェーズ B: ワークフローを設計する

それぞれ単独でランドできる、不可分な単位に分ける。最もリスクの高い未知の部分を最初に置く。足場と検証は、機能より先に用意する（**foundational-thinking** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-foundational-thinking/SKILL.md`））。

- 仕事の前に検証ハーネスを作り、変更前の状態のベースラインを取っておく。そうすれば、チェックを「古い値と新しい値の比較」として読める。
- 後戻りできない設計の決定には、**architect** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/architect/SKILL.md`）を実行する（**arena** を動かすのはこのスキルである）。形がすでに具体的な機械的な仕事では省く。固まった設計をもう一度アリーナにかけるのは、過剰設計である（**laziness-protocol** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-laziness-protocol/SKILL.md`））。
- 何を展開するかを決める。並列化するのは、仕事の切れ目で分けられるところだけにし、ワーカーごとに専用のワークツリーかブランチを用意する（**principle-separate-before-serializing-shared-state** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-separate-before-serializing-shared-state/SKILL.md`））。展開しすぎない。**base-mode** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/base-mode/SKILL.md`）のサブエージェントの節に従い、各サブエージェントの推論レベルを仕事に合わせて選ぶ。
- 設計したフェーズのリストを書き留める。人間がレビューするのは、このリストである。

それから、設計を実行する。そのステップを具体的な項目にして、todo リストのフェーズ C とフェーズ D の間に加える。各ステップはフェーズ C のループの規律に従って実行する。記録を最後にまとめて書くのではなく、ステップがランドするたびに、フェーズ D のログに 1 行ずつ加えていく。

## フェーズ C: ループを回す

どの単位も実験である。仮説を述べ、最小の変更を加え、実物の成果物を使って述語に照らして計測する。前進したら残し、しなかったら元に戻す。**sequence-verifiable-units** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-sequence-verifiable-units/SKILL.md`）に従い、最後にまとめてチェックするのではなく、1 単位ずつ検証してから次を始める。

- 自己申告ではなく、成果物を調べて検証する。あまりにあっさり通ったら、システムより先に、自分の観察の仕方を疑う。
- 委譲した仕事には審査員を付ける。ワーカーがゲートの抜け道を使ったら、リセットして契約を厳しくする。ゲート自体が間違っているなら、迂回せず、専用の変更でゲートを直す。
- 判定は、VERIFIED、NOT VERIFIED、INCONCLUSIVE のいずれかである。INCONCLUSIVE は合格ではない。悪い結果を隠さない。

## フェーズ D: 監査できる記録を残す

**show-me-your-work** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/show-me-your-work/SKILL.md`）で実行をログに残す。figure-it-out で扱う仕事はたいてい規模が大きいので、レビュアーが PR で読めるように記録をコミットする。戻ってきた人間が仕事を信頼できるのは、記録と diff があるからである。

## フェーズ E: 検証して返す

ハーネスだけでなく本物のプロダクトで、全体をフェーズ A の述語に照らして確かめる。同じ訂正が繰り返されていたら、ゲート、lint ルール、チェック、スクリプトのいずれかに組み込む（**encode-lessons-in-structure** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-encode-lessons-in-structure/SKILL.md`））。

**返信:** 設計したプレイブック、厳格さのレベルとその理由、意思決定の記録のパス、述語に照らして検証済みのもの、まだ決まっていないもの。
