### Authoring or modifying a skill（スキルの作成または変更）

**スキルの語り口には、あなたが責任を持つ。**

1. **create-skill** スキル（SKILL.md を書くための Cursor の組み込みスキル）を使う。
2. スキルを検証する。frontmatter に `name` と `description` があること、参照先のファイルが存在すること、スキル間のリンクが切れていないこと。
3. 構造に関わる変更なら、テストケースを作る。主観的な変更なら省く。
4. **Opening a PR** を実行する。

迷ったら削る。決定を変える文章だけを残す。何をするかを書き、理由は省く。理由を書くのは、それがないとルールがわかりにくいときだけにする。語調は適用範囲に合わせる。**encode-lessons-in-structure** 原則スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-encode-lessons-in-structure/SKILL.md`）に従い、構造化された情報源（型、README、設定）を参照させる。ほかのスキルの内容は、言い直さずにパスで参照する。何度も出てくるのに記録されていないワークフローに気づいたら、新しいスキルを提案する。

**返信:** スキルの要約、設計上の主な決定、検証のメモ。
