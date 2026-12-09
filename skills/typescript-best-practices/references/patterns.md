# TypeScript のパターン

`SKILL.md` の各ルールのコード例。根底にある原則は言語に依存しない。**principle-type-system-discipline**（`${CLAUDE_PLUGIN_ROOT}/skills/principle-type-system-discipline/SKILL.md`）と **principle-boundary-discipline**（`${CLAUDE_PLUGIN_ROOT}/skills/principle-boundary-discipline/SKILL.md`）のスキルを参照。

## ブランド型

プリミティブにブランドを付け、取り違えられないようにする。検証は境界で一度だけ行い、下流のコードでは型を信頼する。

```ts
type AgentId = string & { readonly __brand: "AgentId" };

function isAgentId(input: string): input is AgentId {
  return isUUID(input);
}

function parseAgentId(input: string): AgentId {
  if (!isAgentId(input)) throw new Error(`Invalid agent id: ${input}`);
  return input;
}

function focusAgent(id: AgentId): void {
  /* 入力は信頼済み */
}
```

`readonly __brand: 'X'` の形に合わせる。新しい書き方を作らない。

## 判別可能なユニオン

リテラルの判別子でバリアントをモデル化する。どのバリアントにも同じ名前のフィールドがあり、その値はバリアントごとに違うので、ありえない組み合わせは表現できない。

```ts
// 悪い例。boolean とオプショナルだと、矛盾した状態を作れてしまう。
type DiffState = { loading: boolean; diff?: GitDiff; error?: string };

// 良い例。有効な状態しか作れない。
type DiffState =
  | { kind: "loading" }
  | { kind: "ready"; diff: GitDiff }
  | { kind: "error"; error: string };
```

判別子の名前（`kind`、`type`、`tag`）を 1 つ決め、どこでも同じものを使う。

## 構成的なモデル化

緩い型を実行時のチェックで縛るのではなく、正当な値しか作れない部品から型を組み立てる。

空でないもの。可変長タプルで表す:

```ts
type NonEmpty<T> = [T, ...T[]];

// 悪い例: T[] のほかに、どの呼び出し元でも長さのチェックを繰り返さなければならない
function pickWinner(entries: string[]): string {
  if (entries.length === 0) throw new Error("no entries");
  return entries[Math.floor(Math.random() * entries.length)];
}

// 良い例: この型では、空の値を作れない
function pickWinner(entries: NonEmpty<string>): string {
  return entries[Math.floor(Math.random() * entries.length)];
}
```

素の `T[]` を受け取るところでは、ガードで一度だけ絞り込む。その後は、空でないことが型に表れる:

```ts
const isNonEmpty = <T>(arr: T[]): arr is NonEmpty<T> => arr.length > 0;
```

偶数長。ペアで表す:

```ts
type Pairs<T> = [T, T][];
```

時間の範囲。開始と長さで表す:

```ts
// 悪い例: 不変条件がコメントにしか書かれていない
type TimeRange = { start: Date; end: Date }; // start <= end

// 良い例: 終了が開始より前になる範囲を書けない。end は必要なときに導く
type TimeRange = { start: Date; durationMs: number };
```

`durationMs` は素の number のままにする。ブランドを付ける（「ブランド型」に従う）のは、長さを渡すべきところに別の number が渡されそうなときだけで、何にでも付けるわけではない。悪い状態を組み立てられない表現を選び、そのうえで、必要な読み取り方を用意する（`pairs.flat()`、`rangeEnd()` ヘルパー）。

## 最も単純な全域の型

何でも強めればよいわけではない。どの操作も全域なら、`T[]` のままにする:

```ts
const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0); // [] は 0 になる。問題ない
```

緩い型のせいで、使う側が嘘をつかざるをえないときに強める。`!`、`arr[0] as T`、「絶対に起きないはず」の throw が、その兆候である:

```ts
// 悪い例: 値がない場合があることを、コンパイラから隠している
function newestSession(sessions: Session[]): Session {
  return sessions.at(0)!;
}

// 良い例: 入力の型を強める。アサーションが要らなくなる
function newestSession(sessions: NonEmpty<Session>): Session {
  return sessions[0];
}
```

結果を `Session | undefined` に弱めても、全域のシグネチャになる。

## `any` より `unknown`

外部のデータは、常に `unknown` として扱い、使う前に絞り込む。

```ts
// 悪い例
function handle(input: any) {
  return input.foo.bar;
}

// 良い例
function handle(input: unknown) {
  if (typeof input === "object" && input !== null && "foo" in input) {
    // 絞り込み済み。コンパイラがアクセスを検証する
  }
}
```

RPC のペイロード、`JSON.parse`、`postMessage`、IPC、ファイルの内容、環境変数、データベースの結果は、どれも外部のデータである。

## 手書きのガードよりスキーマ

外部のデータ用に、プロパティを 1 つずつ調べる型ガードを書く前に、リポジトリの実行時スキーマライブラリと既存のスキーマを探す。検証は 1 つのスキーマに任せ、TypeScript の型もそこから導く。スキーマ、重複したインターフェース、ガードを別々に持つと、互いにずれていく。

```ts
import { z } from "zod";

const UserSchema = z.object({
  id: z.string().uuid(),
  role: z.enum(["admin", "member"]),
});

type User = z.infer<typeof UserSchema>;

function parseUser(input: unknown): User {
  return UserSchema.parse(input);
}
```

失敗も想定内の分岐なら `safeParse` を使う。リポジトリが別のスキーマライブラリを使っていれば、同じ働きをする推論ヘルパーを使う。ガード 1 つのために、スキーマライブラリを新しく依存関係に加えない。このルールで優先するのは、コードベースですでに使っているスキーマの仕組みである。

## `as` キャストを使わない

どの `as` も、実行時のクラッシュにつながりうる。キャストは、型システムで主張を検証した後だけにする。

```ts
import { z } from "zod";

// 悪い例
const user = data as User;

// 悪い例
function isUser(data: unknown): data is User {
  return typeof data === "object" && data !== null && "id" in data;
}

// 良い例
const userSchema = z.object({ id: z.string(), name: z.string() });
type User = z.infer<typeof userSchema>;

function parseUser(data: unknown): User {
  return userSchema.parse(data);
}
```

型が先にあるなら、バリデーターに、証明する型を注釈する。そうすれば、型の一部しか証明しないバリデーターは、コンパイラに拒否される。下のオブジェクトから `name` を取り除くと、代入がコンパイルエラーになる。

```ts
type User = { id: string; name: string };

const userSchema: z.ZodType<User> = z.object({ id: z.string(), name: z.string() });
```

リファクタリングで既存のコードから `as` をなくすときは、TypeScript が推論できない理由を突き止める:

- 判別子がない: 判別子を加え、判別可能なユニオンに切り替える。
- 元の型が広すぎる（例: `Record<string, unknown>`）: 絞り込む。
- 型のない境界: その形を定めているスキーマでパースする。スキーマを加えるのは、まだないところだけにする。
- 本当に表現できない: ブランド型または `satisfies` を使う。

## 絞り込みの優先順位

良いものから順に、最後の手段まで:

1. **判別可能なユニオンの switch / if。** コンパイラが自動で絞り込む。
2. **`in` 演算子。** `"key" in obj` は、そのキーを含むバリアントに絞り込む。
3. **`typeof` / `instanceof`。** プリミティブとクラスのインスタンスに使う。
4. **ユーザー定義の型ガード。** 上のものでは足りないとき。
5. **`as` キャスト。** 検証の後だけ。

```ts
function area(s: Shape): number {
  if ("radius" in s) return Math.PI * s.radius ** 2; // circle に絞り込み済み
  return s.width * s.height; // rect に絞り込み済み
}
```

## 型ガード

ガードでは、主張していることを実際に検証しなければならない。嘘をつくガードは `as` より悪い。

```ts
function isCircle(s: Shape): s is Shape & { kind: "circle" } {
  return s.kind === "circle";
}
```

できるだけ、判別子による絞り込みを優先する。

## 網羅性

default の分岐で、絞り込まれた値を `never` 型のローカル変数に代入する。

```ts
// 値を返す switch
function area(s: Shape): number {
  switch (s.kind) {
    case "circle":
      return Math.PI * s.radius ** 2;
    case "rect":
      return s.width * s.height;
    default: {
      const _exhaustive: never = s;
      return _exhaustive;
    }
  }
}

// 値を返さない switch
function handle(s: Shape): void {
  switch (s.kind) {
    case "circle":
      drawCircle(s);
      break;
    case "rect":
      drawRect(s);
      break;
    default: {
      const _exhaustive: never = s;
      void _exhaustive;
    }
  }
}
```

値を返す switch では return の形を、文として使う switch では void の形を使う。

## `as` より `satisfies`

`satisfies` なら、リテラル型を広げずに検証できる。

```ts
// 悪い例。型が広がり、リテラル型が失われる。
const config = { theme: "dark", cols: 3 } as Config;

// 良い例。検証しながら、リテラル型も保てる。
const config = { theme: "dark", cols: 3 } satisfies Config;
// config.theme は string ではなく "dark"（リテラル）
```

## 境界での検証

データが入ってくるところで一度だけ検証し、内側では型を信頼する。**principle-boundary-discipline** スキル（`${CLAUDE_PLUGIN_ROOT}/skills/principle-boundary-discipline/SKILL.md`）を参照。

- **ワイヤーフォーマット**（proto、JSON-RPC）: `ignoreUnknownFields` を付けてパースし、前方互換の変更で古いクライアントが壊れないようにする。
- **永続化された JSON:** バージョン付きの blob にし、パースを try/catch で囲む。
- 呼び出しの連鎖の奥で**検証し直さない**。

## スキーマから導いた型

`.proto`、OpenAPI 仕様、GraphQL スキーマ、データベースのマイグレーションのいずれかですでに形が定義されているなら、複製せず、生成された型から導く。

```ts
// 悪い例。形を複製している。スキーマが変わるとずれる。
type CheckSummary = {
  totalCount: number;
  checks: { name: string; status: string }[];
};
function renderChecks(s: CheckSummary) {
  /* ... */
}

// 良い例。生成されたスキーマの型から導く。
import type { ChecksMessage } from "<生成されたモジュール>";
function renderChecks(s: Pick<ChecksMessage, "totalCount" | "checks">) {
  /* ... */
}
```

新しいインターフェースを書く前に、`Pick`、`Omit`、`Parameters`、`ReturnType`、`Awaited`、`typeof` が使えないかを考える。

## オブジェクト引数

```ts
// 悪い例。2 つの引数を入れ替えても、コンパイルが通る。
openFile(uri, {
  startLineNumber: 10,
  startColumn: 1,
  endLineNumber: 10,
  endColumn: 1,
});

// 良い例。順序に左右されず、読めばわかる。
openFile({
  uri,
  selection: {
    startLineNumber: 10,
    startColumn: 1,
    endLineNumber: 10,
    endColumn: 1,
  },
});
```

ホットパスでは使わない。フレームごとのレンダリング、トークナイザー、パーサーのほか、割り当てのコストが問題になる密なループの中は、すべてこれに当たる。
