#!/usr/bin/env python3
"""Reads how healthy a game is from Roblox's Analytics Query API and says it in words (issue 4362).

Read only. The Actions log of this repo is public, so a line is a word (ok, look, bad, not enough data yet) and
never a value: no player count, rate, time or share, and no error text from Roblox. The only numbers printed are
a place version (v118), which the repo names anyway, an HTTP or error code and the days asked for.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). DAYS: how many days back (1 to 27).
Docs: create.roblox.com/docs/cloud/guides/analytics. `--selftest` runs without a key or the network.
"""

import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone

BASE = "https://apis.roblox.com/analytics-query-api/"
OK, LOOK, BAD = "ok", "look", "bad"
NO_DATA = "not enough data yet"  # none, or too few plays for a share: the log does not say which

# Fewer plays than this and a share means nothing: one crash would read as bad.
MIN_PLAYS = 50
# Fewer players at a funnel's first step than this and its biggest drop is chance.
MIN_FUNNEL = 50

# (what it says, metric, the worst day is the "low" or "high" one, look past, bad past)
LEVELS = [
    ("Frame rate on devices, typical", "ClientFpsP50", "low", 40, 25),
    ("Frame rate on devices, slowest tenth", "ClientFpsP10", "low", 20, 12),
    ("Memory on devices, fullest tenth", "ClientMemoryUsagePercentageP90", "high", 80, 92),
    ("Server frame rate, slowest tenth", "ServerFrameRateP10", "low", 50, 30),
]
# Events for each play: (what it says, metric, look past, bad past)
PER_PLAY = [
    ("Crashes on devices", "ClientCrashCount", 0.02, 0.05),
    ("Devices out of memory", "OomUnexpectedExits", 0.02, 0.05),
]
# The funnels the game sends (library/areas/growth/playbooks/funnels.md). Two names: one or the other runs.
FUNNELS = [
    ("onboarding_v3",),
    ("goals_v2",),
    ("playtime_v3",),
    ("wash_v3", "wash_v4"),
    ("return_v2",),
    ("shop_v1",),
    ("starter_v1",),
    ("event_v1",),
]


class ApiError(Exception):
    """A failed read. Its text is a code only, never Roblox's own words."""


def send(method, url, key, body=None):
    request = urllib.request.Request(url, method=method)
    request.add_header("x-api-key", key)
    data = None
    if body is not None:
        request.add_header("Content-Type", "application/json")
        data = json.dumps(body).encode()
    try:
        with urllib.request.urlopen(request, data=data, timeout=60) as reply:
            return json.load(reply)
    except urllib.error.HTTPError as error:
        raise ApiError(f"HTTP {error.code}") from None
    except (OSError, http.client.HTTPException, ValueError):  # no network, a dropped line, half an answer
        raise ApiError("no answer") from None


class Api:
    def __init__(self, universe, key, call=send, wait=time.sleep):
        self.universe, self.key, self.call, self.wait = universe, key, call, wait

    def ask(self, body):
        """One query, with two more tries for a busy server, polled until it is done. Its list of series."""
        url = f"{BASE}v1/universes/{self.universe}/metrics"
        for attempt in range(3):
            try:
                reply = self.call("POST", url, self.key, body)
                break
            except ApiError as error:
                if attempt == 2 or str(error) not in ("HTTP 429", "HTTP 500", "HTTP 503", "HTTP 504", "no answer"):
                    raise
                self.wait(5 * (attempt + 1))
        for _ in range(20):
            if reply.get("done"):
                break
            self.wait(3)
            reply = self.call("GET", BASE + str(reply.get("path", "")).lstrip("/"), self.key)
        if not reply.get("done"):
            raise ApiError("still running")
        if reply.get("error"):
            code = reply["error"].get("code")
            raise ApiError(f"code {code}" if isinstance(code, int) else "an error")
        return (reply.get("response") or {}).get("values") or []


def stamp(when):
    return when.strftime("%Y-%m-%dT%H:%M:%SZ")


def numbers(series):
    return [
        point["value"]
        for one in series
        for point in one.get("dataPoints") or []
        if isinstance(point.get("value"), (int, float)) and point.get("status") != "NotStatisticallySignificant"
    ]


def by_key(series):
    """{the breakdown's value: (its words, the total)} for a query with one breakdown."""
    out = {}
    for one in series:
        cuts = one.get("breakdowns") or []
        if cuts:
            value = str(cuts[0].get("value"))
            out[value] = (str(cuts[0].get("displayValue") or value), sum(numbers([one])))
    return out


def level_word(value, worst, look, bad):
    past = (lambda edge: value < edge) if worst == "low" else (lambda edge: value > edge)
    return BAD if past(bad) else LOOK if past(look) else OK


def step_order(step):
    return (0, int(step), "") if step.isdigit() else (1, 0, step)


def funnel_word(steps):
    """What a funnel's steps say: {step id: (name, players)}. The name of the step most players stop before."""
    ordered = [steps[key] for key in sorted(steps, key=step_order)]
    if not ordered or ordered[0][1] <= 0:
        return NO_DATA
    if any(later[1] > before[1] for before, later in zip(ordered, ordered[1:])):
        return f"{LOOK}: arriving, but a step has more players than the one before it"
    if ordered[0][1] < MIN_FUNNEL or len(ordered) < 2:
        return f"{OK}: arriving"  # too few to say where players stop
    before, after = max(zip(ordered, ordered[1:]), key=lambda pair: pair[0][1] - pair[1][1])
    return f"{OK}: arriving, most players stop between {safe(before[0])} and {safe(after[0])}"


# The shape of our own step names: scrubbed, min_5, wash20, cat_2_done. No space, no capital, no number over 99.
STEP_NAME = re.compile(r"[a-z]+[0-9]{0,2}(_([a-z]+[0-9]{0,2}|[0-9]{1,2}))*")


def safe(name):
    """A step's own name, and nothing else Roblox might send in its place (a count beside it, for one)."""
    return name if len(name) <= 40 and STEP_NAME.fullmatch(name) else "a step with no name"


def read(api, now, days, say):
    """Says one line for each check. Returns how many could not be read."""
    failed = 0
    span = {"startTime": stamp(now - timedelta(days=days)), "endTime": stamp(now)}

    def check(label, work):
        nonlocal failed
        try:
            say(f"- {label}: {work()}")
        except ApiError as error:
            failed += 1
            say(f"- {label}: could not be read ({error})")
        except (KeyError, TypeError, ValueError, AttributeError):
            failed += 1
            say(f"- {label}: could not be read (an answer in a shape this script does not know)")

    def versions():
        hours = {"startTime": stamp(now - timedelta(hours=3)), "endTime": stamp(now)}
        seen = by_key(
            api.ask({"metric": "PeakConcurrentPlayers", "granularity": "HalfHour", "breakdown": ["PlaceVersion"], **hours})
        )
        found = sorted((int(key) for key, (_, total) in seen.items() if key.isdigit() and total > 0), reverse=True)
        return ", ".join(f"v{version}" for version in found[:8]) if found else NO_DATA

    plays = None

    def play_count():
        nonlocal plays
        if plays is None:
            plays = sum(numbers(api.ask({"metric": "TotalSessionsEndedInBucket", "granularity": "OneDay", **span})))
        return plays

    def per_play(metric, look, bad):
        def work():
            total = play_count()
            events = sum(numbers(api.ask({"metric": metric, "granularity": "OneDay", **span})))
            if total <= 0:
                return NO_DATA
            if total < MIN_PLAYS:
                return OK if events == 0 else NO_DATA
            return level_word(events / total, "high", look, bad)

        return work

    def level(metric, worst, look, bad):
        def work():
            values = numbers(api.ask({"metric": metric, "granularity": "OneDay", **span}))
            if not values:
                return NO_DATA
            if "Percentage" in metric and max(values) <= 1:
                values = [100 * value for value in values]  # a share, not a percentage
            return level_word(min(values) if worst == "low" else max(values), worst, look, bad)

        return work

    def server_crashes():
        count = sum(numbers(api.ask({"metric": "ServerCrashCount", "granularity": "OneDay", **span})))
        return level_word(count, "high", 0, 2)

    def funnel(name):
        def work():
            wanted = [{"dimension": "FunnelName", "values": [name], "operation": "In"}]
            body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"], **span}
            return funnel_word(by_key(api.ask({**body, "filter": wanted})))

        return work

    say("### Versions with players on them in the last 3 hours")
    check("Place versions", versions)
    say("### Performance")
    for label, metric, look, bad in PER_PLAY:
        check(label, per_play(metric, look, bad))
    check("Server crashes", server_crashes)
    for label, metric, worst, look, bad in LEVELS:
        check(label, level(metric, worst, look, bad))
    say("### Funnels (Roblox is about a day behind)")
    for names in FUNNELS:
        for name in names:
            check(name + (" (one of the two runs)" if len(names) > 1 else ""), funnel(name))
    return failed


def selftest():
    """No network: made up answers, every one with values that must not show."""
    now = datetime(2026, 12, 25, 12, tzinfo=timezone.utc)
    secret = "KEY-91357"

    def series(values, cut=None):
        points = [{"time": stamp(now), "value": value} for value in values]
        return {"breakdowns": [cut] if cut else [], "dataPoints": points}

    def world(change=None, fail=None):
        answers = {
            "PeakConcurrentPlayers": [
                series([7731, 0], {"dimension": "PlaceVersion", "value": "118"}),
                series([0], {"dimension": "PlaceVersion", "value": "117"}),
            ],
            "TotalSessionsEndedInBucket": [series([48613, 51277])],
            "ClientCrashCount": [series([613])],
            "OomUnexpectedExits": [series([])],
            "ServerCrashCount": [series([0])],
            "ClientFpsP50": [series([57.913])],
            "ClientFpsP10": [series([31.477])],
            "ClientMemoryUsagePercentageP90": [series([0.6143])],
            "ServerFrameRateP10": [series([59.871])],
            "FunnelUserTotalCount": [
                series([4177], {"dimension": "FunnelStep", "value": "2", "displayValue": "scrubbed"}),
                series([9643], {"dimension": "FunnelStep", "value": "1", "displayValue": "picked"}),
                series([3989], {"dimension": "FunnelStep", "value": "10", "displayValue": "paid 3989"}),
            ],
            **(change or {}),
        }
        asked = []

        def call(method, url, key, body=None):
            assert key == secret
            if fail:
                raise ApiError(fail)
            if method == "GET":
                return {"done": True, "response": {"values": answers[asked[-1]]}}
            asked.append(body["metric"])
            return {"done": False, "path": "v1/poll/55219"}  # every answer needs a poll

        return Api("1", secret, call, lambda _: None)

    def lines(**kind):
        out = []
        failed = read(world(**kind), now, 3, out.append)
        return out, failed

    def digits(text):  # what is left once the names we print ourselves are out
        for names in FUNNELS:
            for name in names:
                text = text.replace(name, "")
        for known in ("last 3 hours", "v118", "HTTP 401"):
            text = text.replace(known, "")
        return [letter for letter in text if letter.isdigit()]

    good, failed = lines()
    text = "\n".join(good)
    assert failed == 0, text
    assert "Place versions: v118" in text and "v117" not in text, text
    assert "Crashes on devices: ok" in text and "Devices out of memory: ok" in text, text
    assert "Memory on devices, fullest tenth: ok" in text, text
    assert "most players stop between picked and scrubbed" in text, text
    assert not digits(text), text

    worse = {
        "ClientCrashCount": [series([9000])],
        "ServerCrashCount": [series([1])],
        "ClientFpsP10": [series([8.25])],
        "ClientMemoryUsagePercentageP90": [series([88.31])],
        "FunnelUserTotalCount": [
            series([611], {"dimension": "FunnelStep", "value": "1", "displayValue": "picked"}),
            series([977], {"dimension": "FunnelStep", "value": "2", "displayValue": "scrubbed"}),
        ],
    }
    text = "\n".join(lines(change=worse)[0])
    assert "Crashes on devices: bad" in text and "Server crashes: look" in text, text
    assert "slowest tenth: bad" in text and "fullest tenth: look" in text, text
    assert "goals_v2: look" in text and not digits(text), text

    empty = {name: [] for name in ("PeakConcurrentPlayers", "TotalSessionsEndedInBucket", "FunnelUserTotalCount")}
    text = "\n".join(lines(change={**empty, "ClientFpsP50": []})[0])
    assert f"Place versions: {NO_DATA}" in text and f"typical: {NO_DATA}" in text, text
    assert f"goals_v2: {NO_DATA}" in text and f"Crashes on devices: {NO_DATA}" in text, text

    few = {
        "TotalSessionsEndedInBucket": [series([23])],
        "FunnelUserTotalCount": [
            series([17], {"dimension": "FunnelStep", "value": "1", "displayValue": "4417"}),
            series([13], {"dimension": "FunnelStep", "value": "2"}),
        ],
    }
    text = "\n".join(lines(change=few)[0])
    assert f"Crashes on devices: {NO_DATA}" in text and "goals_v2: ok: arriving\n" in text, text
    assert not digits(text), text

    counted = [
        series([9643], {"dimension": "FunnelStep", "value": "1", "displayValue": "picked 9643"}),
        series([4177], {"dimension": "FunnelStep", "value": "2", "displayValue": "4177 scrubbed"}),
    ]
    text = "\n".join(lines(change={"FunnelUserTotalCount": counted})[0])
    assert "between a step with no name and a step with no name" in text and not digits(text), text
    for name in ("4417", "picked 4177", "4177 picked", "picked_4177", "Step 1 picked 88", "picked (3)", "a@b.c", ""):
        assert safe(name) == "a step with no name", name
    for name in ("scrubbed", "min_30", "day_2", "wash20", "cat_2_done", "spa_tier_2_started", "customer_at_door"):
        assert safe(name) == name, name

    # a line that drops while the answer is read is a line in the log, not the end of the run
    opened = urllib.request.urlopen
    try:
        for error in (http.client.IncompleteRead(b"4177"), ConnectionResetError(), TimeoutError()):

            def drop(*_, error=error, **__):
                raise error

            urllib.request.urlopen = drop
            out = []
            failed = read(Api("1", secret, wait=lambda _: None), now, 3, out.append)
            text = "\n".join(out)
            assert failed == text.count("could not be read (no answer)") > 10 and not digits(text), text
    finally:
        urllib.request.urlopen = opened

    text, failed = lines(fail="HTTP 401")
    text = "\n".join(text)
    assert failed == text.count("could not be read (HTTP 401)") > 10 and secret not in text, text
    print("health self test passed: words only, in good, bad, empty, small and refused answers.")


def main():
    if "--selftest" in sys.argv[1:]:
        selftest()
        return
    universe, key = os.environ.get("UNIVERSE_ID", ""), os.environ.get("ROBLOX_ANALYTICS_KEY", "")
    if not universe.isdigit() or not key:
        sys.exit("UNIVERSE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    days = os.environ.get("DAYS") or "3"
    if not days.isdigit() or not 1 <= int(days) <= 27:
        sys.exit("DAYS is a whole number from 1 to 27 (Roblox keeps performance numbers for 28 days).")

    def say(line):
        print(line, flush=True)
        path = os.environ.get("GITHUB_STEP_SUMMARY")
        if path:
            with open(path, "a", encoding="utf-8") as summary:
                summary.write(line + "\n")

    say(f"## Health, the last {days} days, in words")
    failed = read(Api(universe, key), datetime.now(timezone.utc), int(days), say)
    if failed:
        sys.exit("Some checks could not be read: their lines are above.")


if __name__ == "__main__":
    main()
