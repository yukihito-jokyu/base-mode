# ノートを検索する

ユーザーは、題か本文のテキストでノートを見つけ、一致したノートの中身を確かめられる。一致するものがない状態と、検索が使えない状態も見分けられる。

## サブ機能

- `search-open` は、ブラウザで使える各入口から検索を開く。
- `search-match` は、ノートのデータを変えずに、題と本文で一致したものを返す。
- `search-open-result` は、結果をノートのエディターで開く。
- `search-empty` は、一致するものがないクエリに対して、検索が終わったうえで空であることを示す。
- `search-clear` は、クエリを消し、最近のノートの表示に戻す。
- `search-cli` は、ターミナルからも同じ検索結果を返す。

## たどり着き方（ユーザー視点）

- ブラウザのツールバーで `Search` ボタンを選ぶ。
- 編集できるフィールドの外にフォーカスがある状態で、ブラウザで `/` を押す。
- ターミナルで `notes search <query>` を実行する。

## control-notes での操作

前提条件:

- Notes が `http://127.0.0.1:4173` で正常に動いている。
- 使い捨てのデータディレクトリに、本文が `Draft budget` の `Quarterly plan` がある。
- `control-notes doctor` で、URL とデータディレクトリが期待どおりに表示される。

- **ツールバーの入口。** `Search` ボタンを選ぶ。`control-notes browser click --role button --name "Search"` を実行する。`Search notes` という名前のダイアログが現れ、その検索ボックスにフォーカスが当たる。
- **キーボードの入口。** ダイアログを閉じ、ページにフォーカスし、`/` を押す。`control-notes browser press --key "/"` を実行する。同じダイアログが現れ、ページにスラッシュは入力されない。
- **題の一致。** `quarterly` と入力する。`control-notes browser fill --role searchbox --name "Search notes" --value "quarterly"` を実行する。`Search results` リストに `Quarterly plan` があり、`Grocery list` はない。
- **本文の一致。** クエリを `budget` に置き換える。`control-notes browser fill --role searchbox --name "Search notes" --value "budget"` を実行する。結果に `Quarterly plan` が残り、本文の一致した部分の抜粋も表示される。
- **結果を開く。** `Quarterly plan` を選ぶ。`control-notes browser click --role link --name "Quarterly plan"` を実行する。ダイアログが閉じ、エディターの見出しが `Quarterly plan` になる。
- **空の状態。** 検索を開き直し、`volcano` と入力する。`control-notes browser fill --role searchbox --name "Search notes" --value "volcano"` を実行する。検索が終わると、`No matching notes` という名前のステータスが現れる。
- **クエリをクリアする。** `Clear search` を選ぶ。`control-notes browser click --role button --name "Clear search"` を実行する。検索ボックスが空になり、結果のリストの代わりに `Recent notes` 領域が表示される。
- **CLI での一致。** ターミナルから検索する。`control-notes cli -- notes search "quarterly" --format json` を実行する。終了コードは `0` で、stdout に、題が `Quarterly plan` のオブジェクトが 1 つ含まれる。
- **CLI での不一致。** 存在しない値を検索する。`control-notes cli -- notes search "volcano" --format json` を実行する。終了コードは `0` で、stdout は `[]` である。
- **証明。** 結果が表示された状態を記録する。`control-notes browser snapshot --aria --path artifacts/search/results.aria.txt` と `control-notes browser screenshot --path artifacts/search/results.png` を実行する。どちらの成果物からも、Notes であること、クエリ、`Quarterly plan` がわかる。

## 落とし穴

- エディターか検索ボックスにフォーカスがある状態で `/` を押すと、検索は開かず、その文字が入力される。
- 結果は、短いデバウンスの後に更新される。固定時間のスリープではなく、結果のリストか空のステータスが出るのを待つ。
- アーカイブされたノートは、ユーザーが `Include archived` を有効にしない限り、結果に出ない。
- CLI は、デフォルトでは人間向けの形式で出力する。安定したアサーションには `--format json` を使う。
- 結果を開くと、ブラウザの状態が変わる。別のクエリを証明する前に、検索を開き直す。
