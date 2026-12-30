#!/usr/bin/env bash
# Counts the custom event names the game can send (issue 2988). Roblox tracks at most 100 custom event names per game
# and drops the rest with no error, so a new event past the budget would just never show in Creator Hub. This reads
# every Telemetry.event(...) call under src/server, takes its name, and fails above LIMIT (95: room for names already
# sent by older builds). A name passed through a variable must be listed in INDIRECT below with what it can be, or the
# check fails, so no name slips past the count. Run by the `quick` job and by prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
SRC="$ROOT/games/clean-a-cat/src"
LIMIT="${EVENT_NAME_LIMIT:-95}"
PY=$(command -v python3 || command -v python)
"$PY" -I - "$SRC" "$LIMIT" <<'PYEOF'
import re, sys, pathlib
src, limit = pathlib.Path(sys.argv[1]), int(sys.argv[2])
# Calls whose name is not a string literal: the second argument as written -> the names it can be.
def read_list(path, var):
    text = (src / path).read_text()
    m = re.search(re.escape(var) + r"\s*=\s*table\.freeze\(\{([^}]*)\}", text)
    return re.findall(r'"([a-z0-9_]+)"', m.group(1)) if m else []
def read_const(path, var):
    m = re.search(re.escape(var) + r'\s*=\s*"([a-z0-9_]+)"', (src / path).read_text())
    return [m.group(1)] if m else []
def client_events():
    text = (src / "shared/TelemetryRules.luau").read_text()
    m = re.search(r"local clientEvents[^=]*=\s*\{(.*?)\n\}", text, re.S)
    return re.findall(r"^\s*([a-z0-9_]+)\s*=", m.group(1), re.M) if m else []
INDIRECT = {
    "SceneSkips.EVENT": read_const("shared/SceneSkips.luau", "SceneSkips.EVENT"),
    "LeaveRules.EVENT": read_const("shared/LeaveRules.luau", "LeaveRules.EVENT"),
    "LeaveWhereRules.EVENT": read_const("shared/LeaveWhereRules.luau", "LeaveWhereRules.EVENT"),
    "BuildWaitRules.EVENT": read_const("shared/BuildWaitRules.luau", "BuildWaitRules.EVENT"),
    "ClaimWaitRules.EVENT": read_const("shared/ClaimWaitRules.luau", "ClaimWaitRules.EVENT"),
    "QuitWhenRules.EVENT": read_const("shared/QuitWhenRules.luau", "QuitWhenRules.EVENT"),
    "ReturnWhoRules.EVENT": read_const("shared/ReturnWhoRules.luau", "ReturnWhoRules.EVENT"),
    "`invite_{result}`": ["invite_" + r for r in read_list("shared/FriendViewRules.luau", "FriendViewRules.INVITE_RESULTS")],
    "name": client_events(),  # Telemetry.clientEvent and Telemetry.event's own definition
}
# Files that hand Telemetry.event itself to another module (no call to read here) -> the names that module sends.
HANDED = {
    "server/Services/ShopTrackService.luau": [
        n for v in ("VISIT", "TAB", "TAP") for n in read_const("shared/ShopTrackRules.luau", "ShopTrackRules." + v)
    ],
}
names, unknown = set(), []
for path in sorted(src.joinpath("server").rglob("*.luau")):
    text = path.read_text()
    for m in re.finditer(r"Telemetry\.event\(", text):
        args = text[m.end():m.end() + 300]
        parts = [p.strip() for p in re.split(r",", args, maxsplit=2)]
        if len(parts) < 2:
            continue
        arg = parts[1].split(")")[0].strip()
        lit = re.fullmatch(r'"([a-z0-9_]+)"', arg)
        if lit:
            names.add(lit.group(1))
        elif arg.startswith("name:") or arg in INDIRECT:
            got = INDIRECT.get(arg if arg in INDIRECT else "name", [])
            if not got:
                unknown.append(f"{path.relative_to(src)}: {arg} (resolved to nothing)")
            names.update(got)
        else:
            unknown.append(f"{path.relative_to(src)}: {arg}")
for path in sorted(src.joinpath("server").rglob("*.luau")):
    code = re.sub(r"--.*", "", path.read_text())
    if re.search(r"Telemetry\.event\b(?!\s*\()", code):
        where = path.relative_to(src).as_posix()
        if not HANDED.get(where):
            unknown.append(f"{where}: Telemetry.event handed to another module; list its names in HANDED")
        names.update(HANDED.get(where, []))
# literals passed to Telemetry helpers that call Telemetry.event with a variable name
for path in sorted(src.joinpath("server").rglob("*.luau")):
    for m in re.finditer(r"Telemetry\.(?:milestone|side|clientEvent)\(\s*[A-Za-z_.]+\s*,\s*\"([a-z0-9_]+)\"", path.read_text()):
        names.add(m.group(1))
if unknown:
    print("event-names-check: a Telemetry.event name this check cannot read; add it to INDIRECT:", file=sys.stderr)
    for u in unknown:
        print("  " + u, file=sys.stderr)
    sys.exit(1)
print(f"Custom event names in code: {len(names)} of the {limit} allowed (Roblox tracks 100).")
if len(names) > limit:
    print("event-names-check: too many custom event names. Reuse a name with a field instead of a new name.", file=sys.stderr)
    print("  " + " ".join(sorted(names)), file=sys.stderr)
    sys.exit(1)
PYEOF
