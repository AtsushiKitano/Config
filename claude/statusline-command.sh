#!/bin/sh
# Claude Code status line - mirrors Powerlevel10k prompt elements: dir | vcs | model
input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

# Shorten home directory to ~
home="$HOME"
short_cwd="${cwd/#$home/~}"

# Git branch (skip optional locks)
git_branch=""
if [ -n "$cwd" ] && [ -d "$cwd/.git" ] || git -C "$cwd" rev-parse --git-dir > /dev/null 2>&1; then
    git_branch=$(git -C "$cwd" -c core.hooksPath=/dev/null symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" -c core.hooksPath=/dev/null rev-parse --short HEAD 2>/dev/null)
fi

# Build output
line=""

# Directory
if [ -n "$short_cwd" ]; then
    line="$short_cwd"
fi

# Git branch
if [ -n "$git_branch" ]; then
    line="$line  $git_branch"
fi

# Model
if [ -n "$model" ]; then
    line="$line  $model"
fi

# Context usage
if [ -n "$used" ]; then
    printf_used=$(printf "%.0f" "$used")
    line="$line  ctx:${printf_used}%"
fi

# Session cost
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')
if [ -n "$cost" ]; then
    line="$line  \$$(printf "%.2f" "$cost")"
fi

printf "%s" "$line"
