# ノートを作成する

ユーザーは、ブラウザか CLI から題付きのノートを保存し、書きかけの下書きを取り消し、保存したノートを別の画面で確かめられる。

## サブ機能

- `create-open` は、ブラウザの各入口から空のエディターを開く。
- `create-save` は、題と本文を保存する。
- `create-cancel` は、ブラウザの書きかけの下書きを破棄する。
- `create-cli` は、ターミナルから同じ形のノートを作成する。

## たどり着き方（ユーザー視点）

- ブラウザのツールバーで `New note` ボタンを選ぶ。
- 編集できるフィールドの外にフォーカスがある状態で、ブラウザで `n` を押す。
- ターミナルで `notes create --title <title> --body <body>` を実行する。

## control-notes での操作

前提条件:

- Notes が `http://127.0.0.1:4173` で正常に動いている。
- `Release checklist` という題のノートがない。
- `control-notes doctor` で、URL と使い捨てのデータディレクトリが期待どおりに表示される。

- **エディターを開く。** `New note` を選ぶ。`control-notes browser click --role button --name "New note"` を実行する。`Note editor` という名前のフォームが現れ、`Title` テキストボックスにフォーカスが当たる。
- **内容を入力する。** 題と本文を入力する。`control-notes browser fill --role textbox --name "Title" --value "Release checklist"` と `control-notes browser fill --role textbox --name "Body" --value "Tag and publish"` を実行する。`Save note` ボタンが有効になる。
- **ノートを保存する。** `Save note` を選ぶ。`control-notes browser click --role button --name "Save note"` を実行する。`Note saved` という名前のステータスが現れ、見出しが `Release checklist` になる。
- **保存されたことを確かめる。** ノートの一覧に戻り、ノートを開き直す。`control-notes browser click --role link --name "All notes"` と `control-notes browser click --role link --name "Release checklist"` を実行する。エディターに、保存した値が両方とも表示される。
- **下書きを取り消す。** 新しいノートを開き、`Discard me` と入力し、`Cancel` を選ぶ。`control-notes browser click --role button --name "New note"`、`control-notes browser fill --role textbox --name "Title" --value "Discard me"`、`control-notes browser click --role button --name "Cancel"` を実行する。ノートの一覧に戻り、`Discard me` のリンクはない。
- **CLI の入口。** 2 つ目のノートを作成する。`control-notes cli -- notes create --title "CLI note" --body "Created from terminal" --format json` を実行する。終了コードは `0` で、stdout に新しいノートの ID と題が含まれる。
- **証明。** 保存した両方のノートを `All notes` から開き直す。`control-notes browser snapshot --aria --path artifacts/create-note/list.aria.txt` と `control-notes browser screenshot --path artifacts/create-note/list.png` を実行する。成果物に `Release checklist` と `CLI note` が写っている。

## 落とし穴

- テキストボックスにフォーカスがある状態で `n` を押すと、新しいエディターは開かず、その文字が入力される。
- 題は、保存するときに前後の空白が取り除かれる。下書きの入力値ではなく、画面に表示された題をアサートする。
- 保存のステータスが出ただけでは、証明にならない。一覧からノートを開き直す。
- フィクスチャの後片付けでは `Release checklist` と `CLI note` を取り除くが、証明の成果物は残す。
