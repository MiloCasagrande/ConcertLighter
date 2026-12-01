#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Milo Casagrande
# SPDX-License-Identifier: MPL-2.0
set -euo pipefail

# Navigate to the repository root directory regardless of invocation path
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "==> Checking git working tree status..."
if ! git diff-index --quiet HEAD -- pubspec.yaml pubspec.lock; then
  echo "Error: Uncommitted changes detected in pubspec.yaml or pubspec.lock." >&2
  echo "Please commit or stash your changes before running this script." >&2
  exit 1
fi

MAJOR_FLAG="--major-versions"
if [[ "${1:-}" == "--no-major" ]]; then
  MAJOR_FLAG=""
  echo "==> Upgrading dependencies (within current version constraints)..."
else
  echo "==> Upgrading dependencies (including major versions)..."
fi

if [[ -n "$MAJOR_FLAG" ]]; then
  flutter pub upgrade "$MAJOR_FLAG"
else
  flutter pub upgrade
fi

# Check if dependency files were modified
if git diff --quiet pubspec.yaml pubspec.lock; then
  echo "==> All dependencies are already up-to-date. No changes to commit."
  exit 0
fi

echo "==> Running static analysis (dart analyze)..."
dart analyze

echo "==> Running test suite (flutter test)..."
flutter test

echo "==> Staging updated dependency files..."
git add pubspec.yaml pubspec.lock

COMMIT_MSG="${COMMIT_MSG:-chore: upgrade dependencies}"
echo "==> Committing with message: \"$COMMIT_MSG\""
git commit -m "$COMMIT_MSG"

echo "==> Successfully upgraded dependencies and committed changes:"
git log -1 --stat
