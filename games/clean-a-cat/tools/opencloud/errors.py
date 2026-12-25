#!/usr/bin/env python3
"""PROBE ONLY (issue 4540): does Roblox give this key the error list and its details? Prints shapes, never text."""
import os, re, sys, urllib.parse
from collections import Counter
from datetime import datetime, timedelta, timezone
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from health import Api, ApiError, numbers, send, stamp

FIELDS = "id logSeverity logSource os platform message stacktrace firstSeenUtc firstSeenPlaceVersion".split()
KINDS = [
    ("Script 'x', Line n", r"Script '[^'\n]+', Line \d+"),
    ("x:n", r"(?m)^[\w.@ ]+:\d+"),
    ("x, line n", r"(?m)^[\w.@ ]+, line \d+"),
    ("ServerScriptService.Server.", r"ServerScriptService\.Server\."),
    ("ReplicatedStorage.Shared.", r"ReplicatedStorage\.Shared\."),
    ("PlayerScripts.Client.", r"PlayerScripts\.Client\."),
    ("starts Players.", r"Players\.[^.\n]+\.PlayerScripts"),
    ("CoreGui or CorePackages", r"CoreGui|CorePackages"),
    ("<placeholder>", r"<\w+>"),
]


def main():
    universe, key, place = os.environ["UNIVERSE_ID"], os.environ["ROBLOX_ANALYTICS_KEY"], os.environ["PLACE_ID"]
    api, now = Api(universe, key), datetime.now(timezone.utc).replace(minute=0, second=0, microsecond=0)
    span = {"startTime": stamp(now - timedelta(days=3)), "endTime": stamp(now)}
    hashes = []
    for cuts in (None, ["MessageHash"], ["PlaceVersion"], ["LogSource"], ["LogSeverity"], ["MessageHash", "PlaceVersion"], ["MessageHash", "LogSource"]):
        for step in ("None", "OneDay", "OneHour"):
            body = {"metric": "ErrorCount", "granularity": step, **span}
            if cuts:
                body["breakdown"] = cuts
            try:
                series = api.ask(body)
            except ApiError as error:
                print(f"- ErrorCount by {cuts}, {step}: refused ({error})")
                continue
            print(f"- ErrorCount by {cuts}, {step}: taken, " + ("with data" if numbers(series) else "no data"))
            dims = sorted({re.sub("[^A-Za-z]", "", str(cut.get("dimension"))) for one in series for cut in one.get("breakdowns") or []})
            print(f"  dimensions {dims}")
            if cuts == ["MessageHash"] and series and not hashes:
                hashes = [str(one["breakdowns"][0]["value"]) for one in series if one.get("breakdowns")]
                print("  all plain numbers:", all(re.fullmatch(r"-?\d+", one) for one in hashes))
    for cut, kind in ((None, "no place"), (place, "with place")):
        for size in (1, 10, 50):
            some = hashes[:size]
            if not some:
                continue
            query = [("messageHashIds", one) for one in some] + ([("placeId", cut)] if cut else [])
            url = f"https://apis.roblox.com/universe-performance-raqi/v1/events/logging/universe/{universe}/log-details?" + urllib.parse.urlencode(query)
            try:
                reply = send("GET", url, key)
            except ApiError as error:
                print(f"- details, {kind}, asking {size}: refused ({error})")
                continue
            values = reply.get("values") or []
            print(f"- details, {kind}, asking {size}: taken, " + ("all answered" if len(values) >= len(some) else "some missing" if values else "none"))
            seen = Counter(field for one in values for field in FIELDS if one.get(field) not in (None, ""))
            print("  fields filled:", {field: "all" if seen[field] == len(values) else "some" if seen[field] else "none" for field in FIELDS})
            print("  sources", sorted({str(one.get("logSource")) for one in values} & {"Client", "Server", "client", "server"}),
                  "severities", sorted({str(one.get("logSeverity")) for one in values} & {"Error", "Warning", "Info", "Output"}))
            print("  version type", sorted({type(one.get("firstSeenPlaceVersion")).__name__ for one in values}))
            for field in ("message", "stacktrace"):
                for label, pattern in KINDS:
                    hits = sum(bool(re.search(pattern, str(one.get(field) or ""))) for one in values)
                    print(f"  {field} has {label}:", "all" if values and hits == len(values) else "some" if hits else "none")


if "--selftest" not in sys.argv:
    main()
