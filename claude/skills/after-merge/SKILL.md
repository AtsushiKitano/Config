---
name: after-merge
description: Use this skill when the user says a PR has been merged and asks to move on ("マージしたので次に進んでください", "マージしました", "mergeしたので次の作業に", "merged, next"). Syncs the default branch, cleans up the merged branch, reminds post-merge steps (migrations, deploys), and starts the next task.
---

# after-merge

PR のマージ後の後片付けをして、次の作業を始める。

## 1. マージを確認する

- 作業していたブランチと PR を特定する（現在のブランチ、または `gh pr list --author @me --state merged --limit 5`）。
- `gh pr view <PR> --json state,mergedAt,baseRefName,headRefName` で、本当にマージされているかを確認する。マージされていなければ、ここで止めて報告する。
- 未コミットの変更があれば、消さずに止めて扱いを確認する。

## 2. ブランチを整理する

```sh
git switch <デフォルトブランチ>
git pull --ff-only
git fetch --prune
git branch -d <マージ済みブランチ>
```

- squash / rebase マージで `-d` が失敗する場合は、手順 1 で PR のマージを確認済みのときに限り `-D` で削除する。
- worktree を使っていた場合は `git worktree list` で確認し、そのブランチの worktree を `git worktree remove` する。
- `pull --ff-only` が失敗したら、ローカルのデフォルトブランチに独自のコミットがある。リセットせずに報告する。

## 3. マージ後に必要な作業を伝える

マージした PR の本文・差分を見て、ユーザーが実行する必要のある作業があれば一覧で示す。例：

- DB マイグレーション（マイグレーション用のジョブやコマンドの実行）
- インフラ（`terraform apply`）や、手動でのデプロイ・設定変更
- 環境変数・シークレットの追加

ユーザーの権限で実行するものは、そのまま実行できるコマンドを示す。完了の報告を受けてから、それに依存する作業に進む。

## 4. 次の作業に進む

- プロジェクトに Issue 対応用の Skill（例：`work-issue`）や手順（`CLAUDE.md`）があれば、それに従って次の Issue を始める。
- なければ、マージした PR が閉じた Issue の親（Epic）や関連 Issue、`gh issue list --assignee @me` から次の候補を挙げる。ユーザーが「次に進んで」と言っていて、次の作業が一意に決まる場合はそのまま始め、複数の候補がある場合は推奨を 1 つ示して確認する。
- 次の作業が別の Issue で、このセッションですでに多くのコンテキストを使っている場合（目安: ステータスラインの `ctx` が 50% 以上）は、作業を始める前に新しいセッション（`/clear`）で始めることを提案し、再開に使う一文（例: `work-issue 123`）を示す。
