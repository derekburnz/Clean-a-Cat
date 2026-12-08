#!/bin/bash
# lsp.sh WORKTREE : runs CI's luau-lsp (the real judge) on a worktree and prints only TypeErrors
cd $1/games/clean-a-cat
T=~/.cache/cleanacat-tools
R=$(ls $T/rojo-*/rojo | head -1); L=$(ls $T/luau-lsp-*/luau-lsp | head -1)
TYPES=$(ls ~/.cache/cleanacat-tools/*.d.luau $T/*/*.d.luau /tmp/*.d.luau 2>/dev/null | head -1)
[ -z "$TYPES" ] && TYPES=$(find / -name "globalTypes.None.d.luau" -not -path "*/proc/*" 2>/dev/null | head -1)
$R sourcemap default.project.json -o sourcemap.json >/dev/null
$L analyze --sourcemap=sourcemap.json --definitions="$TYPES" --ignore "Packages/**" --ignore "ServerPackages/**" --ignore "src/server/Vendor/**" src 2>&1 | grep "TypeError\|SyntaxError" | cut -c1-400
rm -f sourcemap.json
echo "lsp done"
(cd $1/games/clean-a-cat/tools/cloudcheck && node analyze.mjs --tests 2>&1 | grep -A1 "ERROR\|^Checked" | cut -c1-400)
echo "analyze done"
