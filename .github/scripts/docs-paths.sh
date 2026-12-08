#!/usr/bin/env bash
# Which files are documents only: no check reads them and the game build never contains them. One list, used by:
#   games/clean-a-cat/tools/check-inputs.sh   leaves them out of the "already passed" hash (check.yml skips work)
#   .github/scripts/automerge.sh              starts no dev publish after merging a pull request that changes only these
#   .github/scripts/docs-only-since-publish.sh  the automatic dev publish skips when only these changed since the last one
#
#   docs/        design docs, reviews, playtests, growth notes
#   library/     the working library (area guides, rules, templates, memory copy; moved here from
#                derekburnz/Clean-a-Cat-Library on 2026-12-08, issue 2084)
#   .claude/     skills and helper roles
#   *.md, LICENSE in the repo root (AGENTS.md, CLAUDE.md, README.md, CHOICES.md)
#
# A new folder or root file counts as part of the game until it is added here, so a mistake can only cost a check run
# or a publish, never skip one. Source this file; it only defines DOCS_RE and docs_only.

# An extended regular expression for one path, from the repo root.
DOCS_RE='^(docs/|library/|\.claude/|[^/]+\.md$|LICENSE$)'

# docs_only: reads paths, one per line, on stdin. True when there is at least one and every one is a document.
docs_only() {
	local list
	list=$(grep -v '^$' || true)
	[ -n "$list" ] || return 1
	! grep -qvE "$DOCS_RE" <<<"$list"
}
