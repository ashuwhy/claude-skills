#!/usr/bin/env bash
# Links this repo's skills into ~/.claude/skills (every Claude account) and ~/.agents/skills
# (Codex, Gemini CLI, opencode, Cursor and other agents that read the shared folder), and
# installs mcp-nap from PyPI.
# Never replaces something it did not create.
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
bin_dir="$HOME/.local/bin"
mkdir -p "$bin_dir"

# Each ~/.claude-account* config dir shares the default account's skills folder.
for account in "$HOME"/.claude-account*/; do
  [ -d "$account" ] || continue
  if [ -e "${account}skills" ] || [ -L "${account}skills" ]; then continue; fi
  ln -s "$HOME/.claude/skills" "${account}skills"
  echo "linked   ${account}skills"
done

for skills_dir in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
  mkdir -p "$skills_dir"
  for skill in "$repo"/skills/*/; do
    name="$(basename "$skill")"
    target="$skills_dir/$name"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "${skill%/}" ]; then
      echo "ok       $name  ($skills_dir)"
    elif [ -e "$target" ] || [ -L "$target" ]; then
      echo "skipped  $name: $target already exists"
    else
      ln -s "${skill%/}" "$target"
      echo "linked   $name  ($skills_dir)"
    fi
  done
done

# 0.2.2 is the first release that survives a removed working directory.
if ! command -v uv >/dev/null; then
  echo "skipped  mcp-nap: needs uv, see https://docs.astral.sh/uv"
elif [ -x "$bin_dir/mcp-nap" ]; then
  echo "ok       mcp-nap  (uv tool upgrade mcp-nap updates it)"
else
  uv tool install "mcp-nap>=0.2.2"
fi
