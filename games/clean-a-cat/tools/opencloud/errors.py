#!/usr/bin/env python3
"""Names the script errors players meet on a game: which script and line, what kind, how often in words (issue 4540).

Read only, with the key and the Analytics Query API of health.py. The Actions log of this repo is public and an error's text
can hold a player's name, so no text from Roblox is ever printed. A line is put together only from: the path of a file that is
in this checkout, a line number, a kind from KINDS, a place version (v120) and our own words. "New" is an error first seen
in VERSION or later. An older one says "on v120 or newer too" when VERSION or a newer one still sends it. A line number is
the one in the build that sent it, not in main.

Needs UNIVERSE_ID, PLACE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). DAYS: how many days back (1 to 27).
VERSION: new since this place version (empty: the newest one an error came from, so give it after a push: a build with no
errors yet is not seen). `--selftest` runs without a key or the network.
Docs: create.roblox.com/docs/cloud/guides/error-reporting
"""

import html
import os
import re
import sys
import time
import urllib.parse
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import Api, ApiError, by_key, send, stamp  # noqa: E402

DETAILS = "https://apis.roblox.com/universe-performance-raqi/v1/events/logging/universe/"
SRC = Path(__file__).resolve().parents[2] / "src"
BATCH = 50  # errors asked for at once
MOST = 1000  # errors looked up in one read, the most frequent first (Roblox takes 60 requests a minute)
SHOWN = 40  # lines in each list
SOME, MANY = 2, 50  # times it happened: once, some, many

# Where the game's scripts run (default.project.json) and the folder each comes from. A client script runs in a copy
# under the player, "Players.<name>.PlayerScripts.Client", so the match starts after the name.
ROOTS = {"ServerScriptService.Server": "server", "ReplicatedStorage.Shared": "shared", "PlayerScripts.Client": "client"}
PLACE = rf"(?P<root>{'|'.join(map(re.escape, ROOTS))})(?P<rest>(?:\.[\w ]+)*)"
IN_MESSAGE = re.compile(rf"\A(?:[^\n:]*\.)?{PLACE}:(?P<line>[0-9]{{1,5}})(?![0-9])")
# A listener that calls itself too deep has no stack trace: the text ends "function on line 1763 in Players.<name>.PlayerScripts.Client.UI.Window"
IN_LISTENER = re.compile(rf"function on line (?P<line>[0-9]{{1,5}}) in (?:[^\n:]*\.)?{PLACE}(?![\w.])", re.I)
IN_TRACE = re.compile(rf"(?:Starter)?{PLACE}(?:', Line |, line |:)(?P<line>[0-9]{{1,5}})(?![0-9])", re.I)

# (what the log says, what the error's text holds). The first that fits.
KINDS = [
    ("not enough memory", r"not enough memory|out of memory"),
    ("ran over the time limit", r"exhausted allowed execution time|script timeout"),
    ("attempt to index nil", r"attempt to index nil"),
    ("a value of the wrong type", r"attempt to (?:index|call|perform|compare|concatenate|iterate|get length|modify)"),
    ("something that is not there", r"is not a valid member of"),
    ("waits for something that never comes", r"infinite yield possible"),
    ("asset refused", r"not authorized to access asset|failed to load|asset.*(?:denied|permission|not approved)"),
    ("parent is locked", r"parent property of .* is locked"),
    ("save store", r"data ?store|memory ?store|profile ?store"),
    ("remote not listened to", r"invocation queue exhausted"),
    ("called itself too deep", r"stack overflow|re-entrancy"),
    ("bad argument", r"invalid argument|unable to (?:cast|assign)|argument #?[0-9]* ?missing|missing argument|expected, got"),
    ("web request", r"\bhttp\b|connectfail|timed ?out"),
    ("ran over the time limit", r"\btimeout\b"),  # a script's own, once a web request is ruled out
]
OTHER = "other"
# An error of no known kind says which of these words its text holds, and nothing else of it (as REASONS in health.py).
WORDS = (
    "event depth thread memory queue limit exhausted deferred yield execution terminated destroyed locked parent property "
    "capability permission asset sound animation mesh image texture font decal load fetch network remote replication "
    "player teleport group badge product purchase receipt profile session key budget throttled missing assets "
    "expected nil number string table cframe vector3 infinite nan deprecated children humanoid animator tween camera "
    "prompt text filter message signal connection callback failed cannot invalid already require module "
    "streaming actor package plugin core command frame gui sync shared wait child"
).split()
# (issue 4953) What a script waits for is named only when it is a word in quotes in our own code, a file of ours or one that
# Roblox's own scripts wait for. The path before it is never printed: it can hold a player's name.
NEVER_COMES = "waits for something that never comes"
WAITED = re.compile(r"infinite yield possible(.*?)WaitFor\w+\W+(\w+)", re.I | re.S)
ROBLOX_NAMES = (
    "Humanoid HumanoidRootPart Head Torso UpperTorso LowerTorso Animator Animate PlayerModule PlayerScripts PlayerGui Backpack "
    "Character CameraModule ControlModule RbxCharacterSounds BubbleChat Chat leaderstats DefaultChatSystemChatEvents Health"
).split()
NOT_IN_CODE = "one not in our code"
# Then where it is waited for says whose it is: a word of this list, the last one in the path. CoreGui is Roblox's own.
UNDER = "CoreGui CorePackages RobloxGui PlayerGui PlayerScripts PlayerModule Backpack Workspace ReplicatedStorage ReplicatedFirst Players".split()
UNNAMED = tuple(f"{NOT_IN_CODE} under {place}" for place in [*UNDER, "somewhere else"])
TW = "failed to load unable download asset id rbxassetid content provider request http invalid empty url temp file not found format unsupported decode unknown error reason code user is not authorized access place experience universe creator owner sound animation mesh image texture decal video font 401 403 404 409 429 500 503 permission approved denied timeout timed type mismatch archived moderated save store profile badge pass product off sale loading fetch data can't play network thumbnail avatar character accessory catalog hash size cdn cannot can not resume dead coroutine attempt index nil with number string table boolean function call a compare perform arithmetic concatenate missing argument expected got member of parent property locked instance destroyed being set part infinite yield possible on waitforchild remote event invocation queue exhausted for did you forget implement onclientevent onserverevent dropped discarded events script exhausted allowed execution time re entrancy depth exceeded maximum humanoid description apply appearance animate animator play track limit tracks requested memory sorted map memorystore datastore internal requests budget throttled after retry key message messaging publish subscribe teleport teleporting players player left the game disconnected session service unavailable analytics funnel economy log custom fields rate limited too many bad gateway html http client connection reset dns resolve net fail connectfail sslconnectfail policy group rank friends list user info name thumbnails motor weld assembly physics streaming csg union collision geometry navigation path agent waypoint raycast tag attribute value was parenting buffer json encode decode cyclic serialization text filter chat translate locale localization config experience notification open cloud api marketplace product info receipt purchase prompt server shutdown bind to close have has been are were sent sending send fired firing fire exceeded exceed exceeds limits unique per minute second seconds maximum max more than this will would be ignored ignoring skipped rejected reporting report reported logged logging logcustomevent logfunnelstepevent logonboardingfunnelstepevent logeconomyevent logprogressionevent analyticsservice telemetry name names cardinality combinations combination values distinct only up please reduce reached reach by it its an in at from please try again later slow down unreliable size payload bytes characters long"
TEXTS_ON = False
NOT_OURS = "no script of ours named"
GONE = "a script of ours that is not in this checkout"


def scripts(src):
    """{"server.Services.SaveService": its path from the src folder's parent} for every script on disk."""
    found = {}
    for path in sorted(src.rglob("*.luau")):
        parts = list(path.relative_to(src).parts)
        parts[-1] = re.sub(r"(\.server|\.client)?\.luau$", "", parts[-1])
        if parts[-1] == "init":
            parts.pop()
        found[".".join(parts)] = path.relative_to(src.parent).as_posix()
    return found


def waited_names(src):
    """Every word in quotes in our own scripts (some wait for a name from a list), every file's name, and Roblox's own."""
    quoted = re.compile(r"""["']([A-Za-z][A-Za-z0-9_]{1,39})["']""")
    paths = list(src.rglob("*.luau"))
    words = {name for path in paths for name in quoted.findall(path.read_text(encoding="utf-8"))}
    return words | {path.name.split(".")[0] for path in paths} | set(ROBLOX_NAMES)


WAITED_NAMES = waited_names(SRC)


def warn_words(src):
    """The words in the text of our own warnings and errors, and Roblox's usual ones."""
    found = set(TW.split())
    for f in src.rglob("*.luau"):
        text = f.read_text(encoding="utf-8")
        for m in re.finditer(r"(?:warn|error|warnOnce)\((.{0,300})", text, re.S):
            for quoted in re.findall(r"""["'`]([^"'`]{3,200})["'`]""", m.group(1)):
                found |= {w.lower() for w in re.findall(r"[A-Za-z]{2,20}", re.sub(r"\{[^}]*\}", " ", quoted))}
    return found


WARN_WORDS = warn_words(SRC)


def text_fits(one):
    """Only our own words, a version and how often in words."""
    shape = re.compile(r"- (?:TEXTS newest [0-9]+|TOTAL|TEXT v[0-9?None]+ (?:client|server|other) (?:error|warning|other): (?P<w>[a-z0-9' ]*))(?: \| (?:since [0-9]+|newest|last hour|older): (?:none|under 1 in 100? h|under 1 in 1 h|1 to 5 an h|over 5 an h))*")
    fits = shape.fullmatch(one)
    odd = re.fullmatch(r"- VNONE (?:versions(?: [0-9]{1,4})*|(?P<w>[a-z ]+) \| trace (?:yes|no))", one)
    if odd:
        return set((odd["w"] or "").split()) <= WARN_WORDS | {"x"}
    clump = re.compile(r"- CLUMP (?:animation|sound|asset|all kinds together)(?: by (?:OperatingSystem|Platform))?: (?:in (?:one|two|a few|many) half hours, the top two hold (?:nearly all|most|some)|share a half hour|share none|mostly(?: (?:iOS|Android|Windows|OSX|PlayStation|Xbox|Phone|Tablet|Computer|Console|Desktop|unread))* ?)")
    if re.fullmatch(r"- SLOTS (?:limit|datastore|memorystore|asset|other) (?:server|client):(?: [0-9]{2}-[0-9]{2}:[03]0 (?:few|some|many|very many),?)*", one) or clump.fullmatch(one):
        return True
    return one == "- (a line of another shape, not shown)" or bool(fits) and set((fits["w"] or "").split()) <= set(TW.split())


def kind_of(text):
    return next((kind for kind, pattern in KINDS if re.search(pattern, text, re.I)), OTHER)


def in_words(text):
    """The words of ours a text holds, " (event, depth)", or nothing."""
    words = [word for word in WORDS if re.search(rf"\b{word}\b", text, re.I)][:6]
    return f" ({', '.join(words)})" if words else ""


def said(text):
    """The kind, and for "other" the words of ours the text holds: "other (event, depth)"."""
    kind = kind_of(text)
    if kind == NEVER_COMES:
        waits = WAITED.search(html.unescape(text))
        if not waits:
            return kind + in_words(re.sub(r"infinite yield", "", text, flags=re.I))
        if waits[2] in WAITED_NAMES:
            return f"{kind} ({waits[2]})"
        places = [place for place in re.findall(r"\w+", waits[1]) if place in UNDER]
        return f"{kind} ({NOT_IN_CODE} under {places[-1] if places else 'somewhere else'})"
    return kind + (in_words(text) if kind == OTHER else "")


def where(message, trace, files):
    """"src/server/Main.server.luau:42", from the error's own start or else the first of our scripts in its stack trace.

    With neither, the file alone when the text starts with its name, as our own warnings do ("DataService: ...")."""
    at = IN_MESSAGE.search(message) or IN_LISTENER.search(message)
    frames = ([at] if at else []) + list(IN_TRACE.finditer(trace))
    roots = {root.lower(): folder for root, folder in ROOTS.items()}
    for frame in frames:
        path = files.get(roots[frame["root"].lower()] + frame["rest"])
        if path:
            return f"{path}:{int(frame['line'])}"
    if frames:
        return GONE
    named = re.match(r"\[?([A-Z][A-Za-z]+)\]?:? ", message)
    paths = {path for path in files.values() if named and Path(path).name.split(".")[0] == named[1]}
    return paths.pop() if len(paths) == 1 else NOT_OURS


def often(count):
    return "many times" if count >= MANY else "some times" if count >= SOME else "once"


def versions_seen(api, place, start, end):
    """The place versions an error came from. (Roblox does not give this game its players by version yet.)"""
    here = [{"dimension": "Place", "values": [place], "operation": "In"}]
    body = {"metric": "ErrorCount", "granularity": "None", "breakdown": ["PlaceVersion"], "filter": here}
    found = by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)}))
    return sorted(int(key) for key, (_, total) in found.items() if key.isdigit() and total > 0)


def by_hash(api, start, end, place=None, versions=None):
    """How often each error came, on these versions of a place only when given. (Roblox takes no version without its place.)"""
    body = {"metric": "ErrorCount", "granularity": "None", "breakdown": ["MessageHash"]}
    if versions:
        only = {"Place": [place], "PlaceVersion": [str(one) for one in versions]}
        body["filter"] = [{"dimension": one, "values": values, "operation": "In"} for one, values in only.items()]
    seen = by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)}))
    return {one: total for one, (_, total) in seen.items() if re.fullmatch(r"-?[0-9]+", one) and total > 0}


def details(api, place, hashes, start, end):
    """Roblox's record of each error, a batch at a time, with two more tries for a busy server."""
    found = []
    for at in range(0, len(hashes), BATCH):
        asked = [("messageHashIds", one) for one in hashes[at : at + BATCH]]
        asked += [("placeId", place), ("startTime", stamp(start)), ("endTime", stamp(end))]
        url = f"{DETAILS}{api.universe}/log-details?{urllib.parse.urlencode(asked)}"
        for attempt in range(3):
            try:
                found += api.call("GET", url, api.key).get("values") or []
                break
            except ApiError as error:
                if attempt == 2 or not re.match(r"HTTP (429|5\d\d)|no answer", str(error)):
                    raise
                api.wait(20 * (attempt + 1))
    return found


def read(api, place, now, days, version, files, say):
    """Says the errors new since a version, then the older ones that still happen."""
    start = now - timedelta(days=days)
    versions = versions_seen(api, place, start, now)
    if not versions and version is None:
        say("- no error came from any version in these days")
        return
    version = version or versions[-1]
    counts = by_hash(api, start, now)
    # An older error that a fix should have ended: does it still come from the new version, or only from servers before it?
    since = [one for one in versions if one >= version]
    still = by_hash(api, start, now, place, since) if since else {}
    hashes = sorted(counts, key=lambda one: (-counts[one], one))
    # One line for each place in the code, kind and side, however many texts it came in
    new, old, on_new = {}, {}, set()
    for one in details(api, place, hashes[:MOST], start, now):
        first = one.get("firstSeenPlaceVersion")
        message = str(one.get("message") or "")
        side = {"client": "device", "server": "server"}.get(str(one.get("logSource")).lower(), "unknown side")
        level = "warning" if str(one.get("logSeverity")).lower() == "warning" else "error"
        key = (level, side, where(message, str(one.get("stacktrace") or ""), files), said(message))
        into = new if isinstance(first, int) and first >= version else old
        into[key] = into.get(key, 0) + counts.get(str(one.get("id")), 1)
        if str(one.get("id")) in still:
            on_new.add(key)

    if TEXTS_ON:
        def tellt(line):
            say(line if text_fits(line) else "- (a line of another shape, not shown)")
        low = lambda x, *ok: str(x).lower() if str(x).lower() in ok else "other"
        # THROWAWAY: how often each text comes for an hour of play, the last hours and the new version against the older ones
        here = {"dimension": "Place", "values": [place], "operation": "In"}
        def hours(frm):
            got = by_key(api.ask({"metric": "PeakConcurrentPlayers", "granularity": "HalfHour", "breakdown": ["PlaceVersion"], "filter": [here], "startTime": stamp(frm), "endTime": stamp(now)}))
            return {int(k): t / 2 for k, (_, t) in got.items() if k.isdigit() and t > 0}
        play = hours(start)
        olds = [v for v in versions if v < version]
        was = by_hash(api, start, now, place, olds)
        newest = by_hash(api, start, now, place, [max(versions)])
        hour_ago = now - timedelta(hours=1)
        last = by_hash(api, hour_ago, now)
        np, op, zp = sum(t for v, t in play.items() if v >= version), sum(t for v, t in play.items() if v < version), play.get(max(versions), 0)
        lp = sum(hours(hour_ago.replace(minute=hour_ago.minute // 30 * 30, second=0, microsecond=0)).values())
        tellt(f"- TEXTS newest {max(versions)}")
        def rate(n, h):
            x = n / h if h else 0
            return "none" if n == 0 else "under 1 in 100 h" if x < .01 else "under 1 in 10 h" if x < .1 else "under 1 in 1 h" if x < 1 else "1 to 5 an h" if x < 5 else "over 5 an h"
        for one in sorted(details(api, place, hashes[:MOST], start, now), key=lambda o: -(newest.get(str(o.get("id")), 0) + still.get(str(o.get("id")), 0))):
            i, m = str(one.get("id")), str(one.get("message") or "").lower()
            if not (still.get(i) or last.get(i)):
                continue
            ws = re.findall(r"[a-z']+|[45][0-9]{2}(?![0-9])", m)
            ok = set(TW.split())
            ws = [x for x in ws if x in ok][:40]
            tellt(f"- TEXT v{one.get('firstSeenPlaceVersion')} {low(one.get('logSource'), 'client', 'server')} {low(one.get('logSeverity'), 'error', 'warning')}: {' '.join(ws)} | since {version}: {rate(still.get(i, 0), np)} | newest: {rate(newest.get(i, 0), zp)} | last hour: {rate(last.get(i, 0), lp)} | older: {rate(was.get(i, 0), op)}")
        bunch = {}
        for o in details(api, place, hashes[:MOST], start, now):
            m = str(o.get("message") or "").lower()
            if str(o.get("logSeverity")).lower() == "warning" and "server" != str(o.get("logSource")).lower():
                continue
            k = "limit" if "sent too many events" in m else "memorystore" if re.search(r"memory ?store|sorted ?map", m) else "datastore" if re.search(r"data ?store|profile ?store", m) else "asset" if "asset" in m else "other"
            bunch.setdefault((k, low(o.get("logSource"), "client", "server")), []).append(str(o.get("id")))
        for (k, side), ids in sorted(bunch.items()):
            slots = {}
            for at in range(0, len(ids), 50):
                for g in api.ask({"metric": "ErrorCount", "granularity": "HalfHour", "breakdown": ["PlaceVersion"], "filter": [here, {"dimension": "MessageHash", "values": ids[at:at + 50], "operation": "In"}], "startTime": stamp(start), "endTime": stamp(now)}):
                    for pt in g.get("dataPoints") or []:
                        if (pt.get("value") or 0) > 0:
                            slots[pt["time"][8:10] + "-" + pt["time"][11:16]] = slots.get(pt["time"][8:10] + "-" + pt["time"][11:16], 0) + pt["value"]
            tellt(f"- SLOTS {k} {side}:" + ",".join(f" {slot} {'few' if n < 5 else 'some' if n < 50 else 'many' if n < 500 else 'very many'}" for slot, n in sorted(slots.items())))
        # the warnings with no version and no known word: only names and words that our own source holds
        src_words = WARN_WORDS
        for o in details(api, place, hashes[:MOST], start, now):
            if str(o.get("logSource")).lower() == "server" and o.get("firstSeenPlaceVersion") is None:
                m = re.sub(r"[0-9]+", " ", str(o.get("message") or ""))
                ws = [w.lower() for w in re.findall(r"[A-Za-z]+", m)]
                known = [w if w in src_words else "x" for w in ws][:30]
                tellt("- VNONE " + " ".join(known) + f" | trace {'yes' if o.get('stacktrace') else 'no'}")
                got = api.ask({"metric": "ErrorCount", "granularity": "None", "breakdown": ["PlaceVersion"], "filter": [here, {"dimension": "MessageHash", "values": [str(o.get("id"))], "operation": "In"}], "startTime": stamp(start), "endTime": stamp(now)})
                tellt("- VNONE versions " + " ".join(sorted(k for k in by_key(got) if k.isdigit())))
        group = {}
        for o in details(api, place, hashes[:MOST], start, now):
            m = str(o.get("message") or "").lower()
            k = "animation" if "animation" in m else "sound" if "load sound" in m else "asset" if "asset" in m and "failed" in m else None
            if k:
                group.setdefault(k, []).append(str(o.get("id")))
        only = [here, {"dimension": "PlaceVersion", "values": [str(v) for v in versions if v >= version], "operation": "In"}]
        where_seen = {}
        for k, ids in group.items():
            got = api.ask({"metric": "ErrorCount", "granularity": "HalfHour", "breakdown": ["PlaceVersion"], "filter": only + [{"dimension": "MessageHash", "values": ids, "operation": "In"}], "startTime": stamp(start), "endTime": stamp(now)})
            slots = {}
            for g in got:
                for pt in g.get("dataPoints") or []:
                    if (pt.get("value") or 0) > 0:
                        slots[pt["time"]] = slots.get(pt["time"], 0) + pt["value"]
            where_seen[k] = set(slots)
            top = sum(sorted(slots.values(), reverse=True)[:2])
            share = top / sum(slots.values()) if slots else 0
            few = "one" if len(slots) == 1 else "two" if len(slots) == 2 else "a few" if len(slots) < 6 else "many"
            tellt(f"- CLUMP {k}: in {few} half hours, the top two hold {'nearly all' if share > .9 else 'most' if share > .6 else 'some'}")
            for cut in ("OperatingSystem", "Platform"):
                try:
                    by = by_key(api.ask({"metric": "ErrorCount", "granularity": "None", "breakdown": [cut], "filter": only + [{"dimension": "MessageHash", "values": ids, "operation": "In"}], "startTime": stamp(start), "endTime": stamp(now)}))
                    tt = sum(t for _, t in by.values()) or 1
                    names = " ".join(n for n in sorted(by, key=lambda n: -by[n][1]) if by[n][1] / tt > .2 and n in ("iOS", "Android", "Windows", "OSX", "PlayStation", "Xbox", "Phone", "Tablet", "Computer", "Console", "Desktop"))
                    tellt(f"- CLUMP {k} by {cut}: mostly {names}")
                except ApiError:
                    tellt(f"- CLUMP {k} by {cut}: mostly unread")
        common = set.intersection(*where_seen.values()) if where_seen else set()
        tellt(f"- CLUMP all kinds together: {'share a half hour' if common else 'share none'}")
        tot = lambda d: sum(d.values())
        tellt(f"- TOTAL | since {version}: {rate(tot(still), np)} | newest: {rate(tot(newest), zp)} | last hour: {rate(tot(last), lp)} | older: {rate(tot(was), op)}")


    def script(key):
        return (*key[:2], key[2].split(":")[0], key[3])

    before = {script(key) for key in old}

    def tell(title, errors, note):
        say(f"### {title}")
        order = sorted(errors, key=lambda key: (key[0] != "error", -errors[key], key))
        for key in order[:SHOWN]:
            level, side, at, kind = key
            say(f"- {level}, {side}, {at}: {kind}, {often(errors[key])}{note(key)}")
        if not errors:
            say("- none")
        if len(order) > SHOWN:
            say("- and more that happen less often")

    moved = "; the same script and kind was there before, so maybe only its text or line changed"
    tell(f"New since v{version}", new, lambda key: moved if script(key) in before else "")
    tell(f"From before v{version}, still seen in these days", old, lambda key: f"; on v{version} or newer too" if key in on_new else "")
    if len(hashes) > MOST:
        say("- the rarest errors were left out of this read")


def selftest():
    """No network: made up answers full of names, texts and values that must not show."""
    files = scripts(SRC)
    assert files.get("server.Main") == "src/server/Main.server.luau", "the src folder is not in this checkout"
    assert files.get("client.UI") == "src/client/UI/init.luau", files.get("client.UI")
    config = "ReplicatedStorage.Shared.LiveFlags"
    assert files.get("shared.LiveFlags") == "src/shared/LiveFlags.luau"
    now = datetime(2026, 12, 25, 12, tzinfo=timezone.utc)
    name = "Kitty_Fan90210"
    client = f"Players.{name}.PlayerScripts.Client"

    # (times, first seen in, side, level, text, stack trace)
    usual = [
        (7319, 120, "Client", "Error", f"{client}.Main:512: attempt to index nil with '{name}'", ""),
        (1, 121, "Server", "Error", f"ServerScriptService.Server.Main:88: {name} has 90210 coins", ""),
        (13, 120, "Server", "Error", f"Script timeout: exhausted allowed execution time {name}",
         f"Script 'ReplicatedStorage.Packages.Thing', Line 4\nScript '{config}', Line 77\nScript 'ServerScriptService.Server.Main', Line 9"),
        (3, 119, "Client", "Warning", f"Infinite yield possible on 'Players.{name}.PlayerScripts.Client:WaitForChild(\"90210\")'", ""),
        (4, 119, "Client", "Warning", "Infinite yield possible on 'ReplicatedStorage.Shared:WaitForChild(\"LiveFlags\")'", ""),
        (4, 119, "Client", "Warning", f"Infinite yield possible on 'Workspace.{name}:WaitForChild(\"HumanoidRootPart\")'", ""),
        (3, 119, "Client", "Warning", f"Infinite yield possible on remote of {name}", ""),
        (3, 119, "Client", "Warning", f"Infinite yield possible on 'Players:WaitForChild(\"{name}\")'", ""),
        (61, 118, "Client", "Error", f"{client}.Main:498: attempt to index nil with 'x90210'", ""),
        (5, 120, "Client", "Error", f"Failed to load sound rbxassetid://90210 for {name}", f"Script '{client}.UI', Line 31"),
        (2, 120, "Server", "Error", f"ServerScriptService.Server.{name}:90210: {name}", ""),
        (4, 120, name, name, f"{name} said ServerScriptService.Server.Main:90210", f"{name} 90210"),
        (2, 120, "Server", "Warning", f"[DataService] {name}: Event depth 90210", ""),
        (2, 120, "Server", "Warning", f"{name}: hello", ""),
        (6, 120, "Client", "Error",
         f"Maximum event re-entrancy depth exceeded for Object.AbsoluteSizeChanged in the function on line 1763 in {client}.UI.Window", ""),
    ]  # fmt: skip

    def world(table=usual, fail=None, sent=True, busy=0):
        left = [busy]

        def call(_method, url, _key, asked=None):
            if fail:
                raise ApiError(fail)
            if asked is None:
                if left[0]:
                    left[0] -= 1
                    raise ApiError("HTTP 429")
                query = urllib.parse.parse_qs(urllib.parse.urlsplit(url).query)
                assert query["placeId"] == ["5"] and len(query["messageHashIds"]) <= BATCH, query
                rows = [(at, table[int(at)]) for at in query["messageHashIds"]]
                return {
                    "values": [
                        {"id": at, "firstSeenPlaceVersion": first, "logSource": side, "logSeverity": level,
                         "message": text, "stacktrace": trace, "os": name, "platform": name}
                        for at, (_, first, side, level, text, trace) in rows
                    ]
                }  # fmt: skip
            assert asked["metric"] == "ErrorCount"
            if asked["breakdown"] == ["MessageHash"]:
                values = {str(at): row[0] for at, row in enumerate(table)}
                if asked.get("filter"):  # only the older error on line 498 still comes from the new version
                    assert [one["values"] for one in asked["filter"]] == [["5"], ["120"]], asked
                    values = {str(at): 1 for at, row in enumerate(table) if "Main:498" in row[4]}
            else:
                assert asked["filter"][0]["values"] == ["5"]
                values = {"119": 3, "120": 4177, "121": 0} if sent else {}
            series = [
                {"breakdowns": [{"value": key, "displayValue": name}], "dataPoints": [{"value": value}]}
                for key, value in values.items()
            ]
            return {"done": True, "response": {"values": series}}

        return Api("1", "KEY-91357", call, lambda _: None)

    def lines(version=None, **kind):
        out = []
        read(world(**kind), "5", now, 3, version, files, out.append)
        text = "\n".join(out)
        leak = leaks(text, files)
        assert not leak, (leak, text)
        return text

    text = lines(busy=2)
    new, old = text.split("### From before v120")
    assert "- error, device, src/client/Main.client.luau:512: attempt to index nil, many times; the same script" in new, text
    assert "- error, server, src/server/Main.server.luau:88: other, once\n" in new, text
    assert "- error, server, src/shared/LiveFlags.luau:77: ran over the time limit, some times\n" in new, text
    assert "- error, device, src/client/UI/init.luau:31: asset refused, some times\n" in new, text
    assert f"- error, server, {GONE}: other, some times\n" in new, text
    assert f"- error, unknown side, {NOT_OURS}: other, some times\n" in new, text
    assert f"- warning, device, {NOT_OURS}: {NEVER_COMES} ({NOT_IN_CODE} under Players), some times" in old, text
    assert f"- warning, device, {NOT_OURS}: {NEVER_COMES} (remote), some times" in old, text
    assert f"- warning, device, {NOT_OURS}: {NEVER_COMES} (LiveFlags), some times" in old, text
    assert f"- warning, device, {NOT_OURS}: {NEVER_COMES} (HumanoidRootPart), some times" in old, text
    assert "- error, device, src/client/UI/Window.luau:1763: called itself too deep, some times" in new, text
    assert "- warning, server, src/server/Services/DataService.luau: other (event, depth), some times" in new, text
    assert "Main.client.luau:498: attempt to index nil, many times; on v120 or newer too" in old and text.count("newer too") == 1, text
    assert "Main.client.luau:498" in old and "Main.client.luau:498" not in new, text
    assert "New since v121\n- error, server, src/server/Main.server.luau:88" in lines(121), "a version by hand"
    assert lines(table=[]).count("- none") == 2
    assert "no error came" in lines(sent=False)
    crowd = [(9, 120, "Server", "Error", f"ServerScriptService.Server.Main:{at}: {name}", "") for at in range(1, 1102)]
    text = lines(table=crowd)
    assert text.count("Main.server.luau") == SHOWN and "and more" in text and "rarest" in text, text
    try:
        lines(fail="HTTP 403")
        raise AssertionError("a refusal must stop the read")
    except ApiError:
        pass
    # the leak check itself: a name, a text or a number put in a line is caught
    for bad in (f"- error, server, {name}: other, once", "- error, server, src/server/Main.server.luau:8: other, 7319 times",
                "- error, server, src/server/Nope.luau:8: other, once", "- attempt to index nil with x",
                "- error, server, src/server/Main.server.luau:8: other (event, kitty), once",
                f"- warning, device, {NOT_OURS}: {NEVER_COMES} (Kitty), once"):  # fmt: skip
        assert leaks(bad, files), bad
    print("errors self test passed: only our script paths, lines, kinds and versions, in usual, busy, empty and refused answers.")


def leaks(text, files):
    """The lines that hold anything but our own words, a file of ours with a line number, a kind and a version."""
    kinds = "|".join(re.escape(kind) for kind in [kind for kind, _ in KINDS] + [OTHER])
    line = re.compile(
        rf"- (?:error|warning), (?:device|server|unknown side), (?P<at>{re.escape(NOT_OURS)}|{re.escape(GONE)}|(?P<path>[^:]+?)(?::[0-9]{{1,5}})?): "
        rf"(?:{kinds}|(?:{OTHER}|{NEVER_COMES}) \((?P<inside>[A-Za-z0-9_, ]+)\)), (?:once|some times|many times)(?:; the same script and kind was there before, so maybe only its text or line changed|; on v[0-9]+ or newer too)?"
    )
    plain = re.compile(
        r"### New since v[0-9]+|### From before v[0-9]+, still seen in these days|- none|- and more that happen less often"
        r"|- the rarest errors were left out of this read"
        r"|- no error came from any version in these days"
    )
    paths = set(files.values())
    found = []
    for one in text.split("\n"):
        if text_fits(one):
            continue
        fits = line.fullmatch(one)
        inside = fits and fits["inside"] or WORDS[0]
        ours = set(inside.split(", ")) <= set(WORDS) or (NEVER_COMES in one and (inside in WAITED_NAMES or inside in UNNAMED))
        if not plain.fullmatch(one) and not (fits and (fits["path"] is None or fits["path"] in paths) and ours):
            found.append(one)
    return found


def main():
    if "--selftest" in sys.argv[1:]:
        selftest()
        return
    global TEXTS_ON
    TEXTS_ON = True
    universe, place = os.environ.get("UNIVERSE_ID", ""), os.environ.get("PLACE_ID", "")
    key, days = os.environ.get("ROBLOX_ANALYTICS_KEY", ""), os.environ.get("DAYS") or "3"
    version = os.environ.get("VERSION", "").strip().removeprefix("v")
    if not universe.isdigit() or not place.isdigit() or not key:
        sys.exit("UNIVERSE_ID, PLACE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    if not days.isdigit() or not 1 <= int(days) <= 27:
        sys.exit("DAYS is a whole number from 1 to 27.")
    if version and not re.fullmatch(r"[0-9]{1,6}", version):
        sys.exit("VERSION is a place version, such as 120.")
    files = scripts(SRC)
    if not files:
        sys.exit("No scripts found: the checkout needs games/clean-a-cat/src.")

    lines = []
    try:
        api = Api(universe, key, send, time.sleep)
        read(api, place, datetime.now(timezone.utc), int(days), int(version or 0), files, lines.append)
    except ApiError as error:
        sys.exit(f"The errors could not be read ({error}).")
    except (KeyError, TypeError, ValueError, AttributeError):
        sys.exit("The errors could not be read (an answer in a shape this script does not know).")
    # Checked again on the real answer: this log is public
    if leaks("\n".join(lines), files):
        sys.exit("Stopped: a line held something other than our own words. Nothing was printed.")
    lines.insert(0, f"## Script errors, the last {days} days. A line number is the one in the build that sent it, not in main")
    print("\n".join(lines))
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf-8") as summary:
            summary.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
