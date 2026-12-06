---
name: commit-push
description: Use this skill when the user asks to commit and/or push changes ("commitして", "pushして", "commit,pushしてください", "コミットして", "変更をpushして"), optionally naming specific files or directories to include. Splits changes into Conventional Commits, checks for secrets and employer info before committing, and pushes to the current branch.
---

# commit-push

変更をコミットして push する。ユーザーがこの Skill を呼んだこと自体が、そのリポジトリへのコミット・push の許可になる（push を頼まれていなければコミットまでで止める）。

## 1. 対象を決める

- `git status --short` と `git diff`（ステージ済みは `git diff --cached`）で変更を確認する。
- ユーザーがファイル・ディレクトリを指定した場合は、それだけを対象にする。
- 指定がない場合は、このセッションで行った作業の変更を対象にする。セッション開始前からあった無関係な変更が混ざっている場合は、含めるかどうかを確認する。
- 生成物・ローカル設定（`settings.local.json`、`.env`、ビルド成果物、キャッシュ）は含めない。

## 2. コミット前の検査

コミットする差分（`git diff --cached`）に対して確認する。問題があればコミットせずに報告する。

- **認証情報**：API キー、トークン、パスワード、秘密鍵、`.env` の中身、サービスアカウントの JSON。
- **公開リポジトリ**（`gh repo view --json visibility -q .visibility` が `PUBLIC`）の場合：勤務先の情報（社内のリポジトリ名・URL・メールアドレス・プロジェクト名）や、ユーザー名入りの絶対パス。
- **大きなファイル・バイナリ**：意図したものか確認する。

## 3. コミット

- 変更を意味のまとまりごとに分け、Conventional Commits 形式（`feat:` `fix:` `docs:` `refactor:` `chore:` `test:` など、必要ならスコープ付き）で書く。1 つのまとまりなら 1 コミットでよい。
- メッセージの本文は、プロジェクトの既存のコミット（`git log --oneline -20`）の言語・書き方に合わせる。
- ステージは対象ファイルを明示して行う（`git add -A` で無関係なものを巻き込まない）。
- pre-commit フックが失敗したら `--no-verify` で回避せず、原因を直して新しいコミットとして作り直す（`--amend` しない）。

## 4. push

- 現在のブランチに push する。上流が未設定なら `git push -u origin HEAD`。
- 現在のブランチがデフォルトブランチで、そのリポジトリが PR 経由で取り込む運用（ブランチ保護がある、履歴が PR のマージで構成されているなど）なら、push する前に確認する。
- force push は、ユーザーが明示的に指示した場合以外は行わない。push が拒否された場合（non-fast-forward）は、`git fetch` で状況を確認して報告し、rebase や force push は勝手に行わない。

## 5. 報告

- 作成したコミット（`git log --oneline` の該当部分）と push 先を示す。
- そのブランチに PR があれば `gh pr view --json url -q .url` で URL を添える。PR がなく、作るべき運用なら作成するか確認する。
