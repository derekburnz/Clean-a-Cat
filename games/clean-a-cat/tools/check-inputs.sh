#!/usr/bin/env bash
# Prints one hash of every file the check gate and the tests can read, at the commit checked out (HEAD), or at the
# commit given as the one argument (tools/full-pass.sh and the full check watch ask about commits of main).
#
# .github/workflows/check.yml names its "already passed" markers after it: two commits with the same hash hold the
# very same files for the checks, so the second one need not run them again. The hash covers every file in the repo
# (path, mode and content, from git's own list) except the documents no check reads: docs/, library/, .claude/ and
# the root *.md and LICENSE. That list lives in .github/scripts/docs-paths.sh (DOCS_RE), shared with the dev publish.
# A new folder or root file counts as read until it is added there, so a mistake can only cost time, never skip a check.
# Needs only the list of files, not their contents (works in a checkout made with --filter=blob:none).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
# shellcheck source=../../../.github/scripts/docs-paths.sh
source .github/scripts/docs-paths.sh
# git ls-tree prints "mode type sha<TAB>path"; the path part is matched against DOCS_RE (its ^ becomes the tab).
git ls-tree -r "${1:-HEAD}" |
	grep -v -E "$(printf '\t')${DOCS_RE#^}" |
	git hash-object --stdin
