---
name: principle-migrate-callers-then-delete-legacy-apis
description: "古い API の呼び出し元が残っている状態で、新しい内部 API を導入するときに適用する。互換レイヤーを残す代わりに、呼び出し元の移行と古い API の削除を同じウェーブで行う。"
disable-model-invocation: true
---

# Migrate Callers Then Delete Legacy APIs（呼び出し元を移行してからレガシー API を削除する）

- テストは新しい契約をアサートするように更新し、リファクタリング前の実装の詳細を守っているだけのテストは削除する

**適用する場面:**
- 後方互換性に依存している外部の利用者がいない
- 足並みをそろえた破壊的変更を、プロジェクトが受け入れられる
- 新しい API が、単純化やリファクタリングの取り組みの一部である
