#!/bin/bash
# PostToolUse hook: Claude が Edit/Write したファイルを、拡張子に応じたフォーマッタで整形する。
# フォーマッタが無い・失敗した場合は何もしない（編集自体は妨げない）。
# prettier はプロジェクトの node_modules にあるものだけを使う（npx でダウンロードしない）。

file=$(jq -r '.tool_input.file_path // empty')
[ -n "$file" ] && [ -f "$file" ] || exit 0

case "$file" in
*.go)
	command -v gofmt >/dev/null 2>&1 && gofmt -w "$file"
	;;
*.tf | *.tfvars)
	command -v terraform >/dev/null 2>&1 && terraform fmt "$file" >/dev/null
	;;
*.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs | *.css | *.scss | *.vue)
	dir=$(dirname "$file")
	while [ "$dir" != "/" ]; do
		if [ -x "$dir/node_modules/.bin/prettier" ]; then
			"$dir/node_modules/.bin/prettier" --write --ignore-unknown --log-level warn "$file"
			break
		fi
		dir=$(dirname "$dir")
	done
	;;
*.py)
	command -v ruff >/dev/null 2>&1 && ruff format --quiet "$file"
	;;
esac
exit 0
