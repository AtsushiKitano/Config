#!/bin/bash
# 1Password CLI 経由で Context7 の API キーを取得し、Claude Code にユーザースコープの MCP サーバーとして登録する。
# API キーは ~/.claude.json（リポジトリ外）にだけ書き込まれる。
#
# 事前準備 (1度だけ):
#   1. https://context7.com/dashboard でアカウントを作り、API キーを発行する。
#   2. 1Password に API Credential Item を作成する (タイトル: "Context7")
#      フィールド:
#        - credential : <ctx7sk- で始まる API キー>
#   3. `op signin` で CLI 認証を済ませる (アプリ連携でも可)。
#
# `op` リファレンスは環境変数 CONTEXT7_OP_REF で上書き可能 (デフォルト: op://Private/Context7/credential)。
set -euo pipefail

for cmd in op claude; do
	if ! command -v "$cmd" >/dev/null 2>&1; then
		echo "Error: $cmd が見つかりません。" >&2
		exit 1
	fi
done

REF="${CONTEXT7_OP_REF:-op://Private/Context7/credential}"

echo "=== Context7 MCP setup via 1Password ==="
echo "Reading from: $REF"

key=$(op read "$REF")
if [ -z "$key" ]; then
	echo "Error: 1Password から API キーを取得できませんでした。" >&2
	exit 1
fi

# 既存の登録を置き換える
claude mcp remove --scope user context7 >/dev/null 2>&1 || true
claude mcp add --scope user -e "CONTEXT7_API_KEY=$key" context7 -- npx -y @upstash/context7-mcp

echo "Done. Claude Code を再起動すると反映されます。"
echo "claude.ai の Context7 コネクタと重複する場合は、claude.ai の Settings > Connectors で切断してください。"
