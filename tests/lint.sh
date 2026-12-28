#!/usr/bin/env bash
# Run shellcheck on every shell script in the repository.
set -euo pipefail
cd "$(dirname "$0")/.."
files=()
while IFS= read -r -d '' f; do
  if head -n1 "$f" | grep -qE '^#!.*\b(ba|da)?sh\b' || grep -q '^# shellcheck shell=' "$f"; then
    files+=("$f")
  fi
done < <(git ls-files -z --cached --others --exclude-standard)
echo "shellcheck: ${#files[@]} files"
shellcheck -x -S warning "${files[@]}"
