import type * as T from "./types.ts";
export const renderJson = (verdict: T.WatcherVerdict): string =>
  `${JSON.stringify(verdict)}\n`;
function ciCell(row: T.PrSnapshot): string {
  if (row.kind !== "open") return "—";
  const was = row.ci.hadPreviousPassingCi ? "、以前は ✅" : "";
  switch (row.ci.kind) {
    case "ci-clean":
      return "✅";
    case "ci-pending":
      return `⏳ 保留中 ${row.ci.pending.length} 件${was}`;
    case "ci-failing":
      return `❌ 失敗 ${row.ci.failed.length} 件${row.ci.pending.length ? `、保留中 ${row.ci.pending.length} 件` : ""}${was}`;
    case "ci-github-rejected":
      return `❌ GitHub がチェックの失敗を報告${was}`;
    default: {
      const exhaustive: never = row.ci;
      return exhaustive;
    }
  }
}
function reviewCell(row: T.PrSnapshot): string {
  if (row.kind !== "open") return "—";
  const open = row.threads.length;
  return row.reviewAutomationRunning
    ? open
      ? `🤖 実行中、未解決 ${open} 件`
      : "🤖 実行中"
    : open
      ? `📝 未解決 ${open} 件`
      : "✅";
}
function mergeCell(row: T.PrSnapshot): string {
  if (row.kind === "merged") return "✅ マージ済み";
  if (row.kind === "closed") return "❌ クローズ済み";
  if (row.facts.isDraft) return "⏸ ドラフト";
  if (row.facts.reviewDecision === "CHANGES_REQUESTED")
    return "⚠️ 変更要求あり";
  return row.facts.mergeable === "CONFLICTING" ||
    row.facts.mergeStateStatus === "DIRTY" ||
    row.facts.mergeStateStatus === "CONFLICTING"
    ? "⚠️ コンフリクト"
    : "✅";
}
export function renderStatusTable(rows: T.NonEmpty<T.PrSnapshot>): string {
  const lines = ["| PR | CI | レビュー | マージ |", "| --- | --- | --- | --- |"];
  for (const row of rows) {
    const url = `https://github.com/${row.context.owner}/${row.context.repo}/pull/${row.context.number}`;
    lines.push(
      `| [#${row.context.number}](${url}) | ${ciCell(row)} | ${reviewCell(row)} | ${mergeCell(row)} |`
    );
  }
  return `${lines.join("\n")}\n`;
}
function threadLine(thread: T.ReviewThread): string {
  const comment = thread.firstComment;
  return [
    thread.id,
    comment?.path ?? "None",
    comment?.line ?? "None",
    comment?.authorLogin ?? "None",
    `isBugBot=${thread.isBugbot}`,
    `bugbotReviewPasses=${thread.bugbotReviewPasses}`,
    (comment?.body ?? "").split(/\r?\n/, 1)[0]?.slice(0, 180) ?? "",
  ].join(" ");
}
type StatusQueryBlocker = {
  readonly kind: "status-query";
  readonly failures: number;
  readonly failure: { readonly detail: string };
};
function renderBlocker(blocker: T.MergeBlocker | StatusQueryBlocker): string {
  switch (blocker.kind) {
    case "merge-conflicts":
      return [
        "BLOCKER: merge-conflicts",
        `pr=${blocker.pr.number}`,
        `mergeable=${blocker.facts.mergeable}`,
        `mergeStateStatus=${blocker.facts.mergeStateStatus}`,
        "action=CI を待つ前に、マージコンフリクトを解消する",
      ].join("\n");
    case "review-threads":
      return [
        "BLOCKER: review-threads",
        `pr=${blocker.pr.number}`,
        `unresolved=${blocker.threads.length}`,
        ...blocker.threads.map(threadLine),
      ].join("\n");
    case "failing-checks": {
      const failed = blocker.ci.kind === "ci-failing" ? blocker.ci.failed : [];
      const details = failed.map(
        (check) =>
          `${check.name} ${check.reportedState} ${check.description} ${check.link}`
      );
      if (blocker.ci.kind === "ci-github-rejected")
        details.push(
          `mergeStateStatus=${blocker.ci.github.mergeStateStatus}`,
          `headRollupState=${blocker.ci.github.headRollupState}`
        );
      return [
        "BLOCKER: failing-checks",
        `pr=${blocker.pr.number}`,
        `failed=${failed.length}`,
        ...details,
      ].join("\n");
    }
    case "merge-gate": {
      const action =
        blocker.reason === "closed-without-merge"
          ? "クローズされた PR を復元するか、キューに入ったスタックから取り除く"
          : blocker.reason === "draft-pr"
            ? "マージキューを待つ前に、PR をレビュー可能にする"
            : "マージキューを待つ前に、変更要求のレビューを解決する";
      return [
        `BLOCKER: ${blocker.reason}`,
        `pr=${blocker.pr.number}`,
        `action=${action}`,
      ].join("\n");
    }
    case "status-query":
      return [
        "BLOCKER: status-query",
        `failures=${blocker.failures}`,
        `detail=${blocker.failure.detail}`,
        "action=現在の PR のコンテキスト、GitHub の認証、API の可用性を検証し、それから監視を再開する",
      ].join("\n");
    default: {
      const exhaustive: never = blocker;
      return exhaustive;
    }
  }
}
export function renderPretty(verdict: T.WatcherVerdict): string {
  switch (verdict.kind) {
    case "QUEUE":
      return `QUEUE: ${verdict.queue.length} 件の PR を下から上の順に捕捉: ${verdict.queue.map((pr) => `#${pr.number}`).join(",")}\n`;
    case "STATUS":
      return renderStatusTable(verdict.rows);
    case "WAITING":
      return verdict.reason.kind === "pending-checks"
        ? `WAITING: frontier=#${verdict.frontier.number}; ${verdict.reason.pending.length} 件のチェックが保留中\n`
        : `WAITING: frontier=#${verdict.frontier.number} に妨げなし。マージキューを待機中（未マージの PR ${verdict.reason.unmergedCount} 件）\n`;
    case "ADVANCE":
      return `ADVANCE: merged #${verdict.merged.number}; next=#${verdict.frontier.number}; remaining=${verdict.remaining}\n`;
    case "RETRY":
      return `RETRY: GitHub の状態の問い合わせに失敗。${verdict.retryInSeconds} 秒後にリトライ\ndetail=${verdict.failure.detail}\n`;
    case "BLOCKER":
      return `${renderBlocker(verdict.blocker)}\n`;
    case "READY": {
      const detail =
        verdict.scope.kind === "single" && verdict.scope.pr.kind === "ready-pr"
          ? `\nmergeStateStatus=${verdict.scope.pr.proof.ci.github.mergeStateStatus}\nreviewDecision=${verdict.scope.pr.proof.gate.reviewDecision}\nisDraft=${verdict.scope.pr.proof.gate.draft === "draft-allowed"}${verdict.scope.pr.proof.gate.draft === "draft-allowed" ? "\nnote=ドラフトは許可されている（--allow-draft）。ドラフトのままにし、レビュー可能にしない" : ""}`
          : "";
      return `READY: マージコンフリクトなし、未解決のレビュースレッドなし、失敗または保留中のチェックなし${detail}\n`;
    }
    case "COMPLETE":
      return `COMPLETE: キューに入ったスタックがマージされた（PR ${verdict.queue.length} 件）\n`;
    case "TIMEOUT":
      if (verdict.reason.kind === "pending-checks")
        return "TIMEOUT: チェックがまだ保留中\n";
      if (verdict.reason.kind === "status-unavailable")
        return "TIMEOUT: GitHub の状態が利用できないままだった\n";
      return `TIMEOUT: キューに入ったスタックに、未マージの PR がまだ ${verdict.reason.unmergedCount} 件ある; frontier=#${verdict.reason.frontier.number}\n`;
    default: {
      const exhaustive: never = verdict;
      return exhaustive;
    }
  }
}
