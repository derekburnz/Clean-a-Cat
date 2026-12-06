#!/usr/bin/env bash
# Prints one hash of every file the check gate and the tests can read, at the commit checked out (HEAD).
#
# .github/workflows/check.yml names its "already passed" markers after it: two commits with the same hash hold the
# very same files for the checks, so the second one need not run them again. The hash covers every file in the repo
# (path, mode and content, from git's own list) except the ones no check reads:
#   docs/        design docs, reviews, playtests, growth notes
#   .claude/     skills and helper roles
#   *.md, LICENSE in the repo root
# A new folder or root file counts as read until it is added here, so a mistake can only cost time, never skip a check.
# Needs only the list of files, not their contents (works in a checkout made with --filter=blob:none).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git ls-tree -r HEAD |
	grep -v -E "$(printf '\t')(docs/|\.claude/|[^/]+\.md\$|LICENSE\$)" |
	git hash-object --stdin
