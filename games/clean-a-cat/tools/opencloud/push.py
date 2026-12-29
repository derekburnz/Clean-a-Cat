#!/usr/bin/env python3
"""Holds a place version against the ones before it, in words (issue 4841): is a live push worse than what it replaced?

A push with no restart leaves the old servers running, so a read "since the minute of the push" mixes both builds. Roblox
splits its own performance numbers by place version, so here the players of one build are held against those of the others.
Server crashes and sales have no version: they are read since the new version's first players, against the days before.

Read only, with the key and the Analytics Query API of health.py. The log is public: a line is a word (ok, look, bad, not
enough play yet) and a place version (v125), never a count, a rate, a time or money. A look is a place to look, not proof:
a new version has more joins and shorter visits for each hour of play than one that has been on for days.

Needs UNIVERSE_ID, PLACE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). VERSION: the version to look at.
DAYS: how many days back the versions before it are read (1 to 27). `--selftest` runs without a key or the network.
"""

import os
import re
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import BAD, FEW, LOOK, NOT_GIVEN, OK, SURE, Api, ApiError, against, by_key, middle, numbers, stamp  # noqa: E402

HALF_HOUR = timedelta(minutes=30)
NOT_YET = "not enough play yet"
# How much play a reading covers, in hours of one player: under the first hardly any, and so on. Under ENOUGH no line
# but the count of play itself says anything.
PLAY = [(10, "hardly any play yet"), (50, "a little play"), (250, "some play"), (float("inf"), "a lot of play")]
ENOUGH = 10
# A share of the players online now that are on the new version
NOW_ON = [(0.1, "hardly anyone"), (0.4, "some"), (0.6, "about half"), (0.95, "most"), (float("inf"), "nearly all")]
SYSTEMS = ("iOS", "Android", "Windows", "OSX", "PlayStation", "Xbox")
# (what it says, metric, how many times the others' rate before it is worth a look, or bad)
RATES = [
    ("Script errors and warnings", "ErrorCount", 1.5, 3),
    ("Crashes on devices", "ClientCrashCount", 1.5, 3),
    ("Devices out of memory", "OomUnexpectedExits", 1.5, 3),
]
# (what it says, metric, the worse way, how far from the others' middle in parts of it is a look, or bad)
LEVELS = [
    ("Frame rate on devices, typical", "ClientFpsP50", "low", 0.10, 0.25),
    ("Frame rate on devices, slowest tenth", "ClientFpsP10", "low", 0.15, 0.30),
    ("Memory on devices, fullest tenth", "ClientMemoryUsagePercentageP90", "high", 0.10, 0.25),
    ("Work a frame gives the device", "ClientCpuTimeAvg", "high", 0.15, 0.30),
    ("Time in the game, typical visit", "SessionDurationSecondsP50", "low", 0.25, 0.50),
]


# How far a level is from the other side's, in parts of it
FAR = [
    (-0.25, "much lower"),
    (-0.10, "lower"),
    (-0.04, "a little lower"),
    (0.04, "the same"),
    (0.10, "a little higher"),
    (0.25, "higher"),
    (float("inf"), "much higher"),
]
# Held side by side, by these kinds of players and by these metrics of LEVELS
# Phones are never one kind: iPhones draw faster than most Android phones, so the mix alone would move the middle
# Under ENOUGH hours on the new version a kind is not named: one slow computer would speak for all of them
KINDS = {
    "iPhones": {"OperatingSystem": "iOS", "Platform": "Phone"},
    "iPads": {"OperatingSystem": "iOS", "Platform": "Tablet"},
    "Android phones": {"OperatingSystem": "Android", "Platform": "Phone"},
    "Android tablets": {"OperatingSystem": "Android", "Platform": "Tablet"},
    "Windows": {"OperatingSystem": "Windows"},
    "Consoles": {"Platform": "Console"},
}
BESIDE = [("frame rate", "ClientFpsP50", -1), ("slowest tenth", "ClientFpsP10", -1), ("memory", "ClientMemoryUsagePercentageP90", 1)]


def word_for(value, table):
    return next(word for edge, word in table if value < edge)


def read(api, place, now, days, version, say):
    """Says one line for each check. Returns how many could not be read."""
    failed = 0
    now = now.replace(minute=now.minute // 30 * 30, second=0, microsecond=0)  # whole half hours, as Roblox gives them
    span = {"startTime": stamp(now - timedelta(days=days)), "endTime": stamp(now)}
    here = [{"dimension": "Place", "values": [place], "operation": "In"}]
    mine = str(version)

    def check(label, work):
        nonlocal failed
        try:
            say(f"- {label}: {work()}")
        except ApiError as error:
            if str(error) == "HTTP 400, code 2001, about universe":
                say(f"- {label}: {NOT_GIVEN}")
                return
            failed += 1
            say(f"- {label}: could not be read ({error})")
        except (KeyError, IndexError, TypeError, ValueError, AttributeError):
            failed += 1
            say(f"- {label}: could not be read (an answer in a shape this script does not know)")

    def split(metric, granularity="HalfHour", kind=None):
        """Roblox's series of a metric, one for each place version, of one kind of players when it is named."""
        only = here + [{"dimension": cut, "values": [value], "operation": "In"} for cut, value in (kind or {}).items()]
        found = api.ask({"metric": metric, "granularity": granularity, "breakdown": ["PlaceVersion"], "filter": only, **span})
        return [one for one in found if one.get("breakdowns")]  # one with no version named is nobody's (seen 2026-12-28)

    def times(series, name=None):
        """{the half hour: players online} of one version, or of all of them together."""
        out = {}
        for one in series:
            if name is None or str(one["breakdowns"][0].get("value")) == name:
                for point in one.get("dataPoints") or []:
                    if isinstance(point.get("value"), (int, float)) and point["value"] > 0:
                        out[point["time"]] = out.get(point["time"], 0) + point["value"]
        return out

    online = split("PeakConcurrentPlayers")
    on_it, everyone = times(online, mine), times(online)
    # Hours of one player: the most online in each half hour, halved. A little high, and the same for every version.
    played = {name: total / 2 for name, (_, total) in by_key(online).items() if name.isdigit() and total > 0}
    older = {name: hours for name, hours in played.items() if int(name) < version}
    new_play, old_play = played.get(mine, 0), sum(older.values())

    def rate(metric, look, bad):
        def work():
            if new_play < ENOUGH or old_play < ENOUGH:
                return NOT_YET
            count = {name: total for name, (_, total) in by_key(split(metric, "None" if metric == "ErrorCount" else "HalfHour")).items()}
            new, old = count.get(mine, 0), sum(count.get(name, 0) for name in older)
            if new <= 0:
                return f"{OK}: none so far"
            usual = old / old_play * new_play  # how many it would have if it were like the versions before it
            # Few of them, or no more than chance gives: one player can bring several
            if new < FEW / 2 or new - usual <= SURE * max(usual, 1) ** 0.5:
                return f"{OK}: no more than before" + ("" if usual >= FEW else ", few so partly chance")
            more = new / usual if usual > 0 else float("inf")
            return f"{BAD}: many more than before" if more >= bad else f"{LOOK}: more than before" if more >= look else f"{OK}: about as before"

        return work

    def sides(metric, kind=None):
        """The half hours of the new version, and of the versions before it."""
        values = {}
        for one in split(metric, kind=kind):
            values.setdefault(str(one["breakdowns"][0].get("value")), []).extend(value for value in numbers([one]) if value > 0)
        return values.get(mine) or [], [value for name in older for value in values.get(name) or []]

    def moved(new, old, sign):
        """(how far in parts of the old middle, whether one in ten stretches of the old half hours was as bad)."""
        far = sign * (middle(new) - middle(old)) / middle(old)
        stretches = [sign * middle(old[at : at + len(new)]) for at in range(0, len(old) - len(new) + 1)]
        as_bad = sum(one >= sign * middle(new) for one in stretches)
        return far, bool(stretches) and as_bad * 10 >= len(stretches)

    def level(metric, worse, look, bad):
        """Whether the middle moved the worse way, further than as many half hours of the versions before it did by chance,
        and on which systems: a new version's first players can simply have weaker devices."""
        sign = 1 if worse == "high" else -1

        def work():
            if new_play < ENOUGH or old_play < ENOUGH:
                return NOT_YET
            new, old = sides(metric)
            if len(new) < 3 or len(old) < 3:
                return NOT_YET
            far, usual = moved(new, old, sign)
            if far <= look:
                return f"{OK}: better than before" if far < -look else f"{OK}: about as before"
            if usual:
                return (
                    f"{OK}: lower than most of the time before, but no more than at times before"
                    if worse == "low"
                    else f"{OK}: higher than most of the time before, but no more than at times before"
                )
            on = []
            for system in SYSTEMS:
                kind = {"OperatingSystem": system}
                new, old = sides(metric, kind)
                if len(new) >= 3 and len(old) >= 3 and sum(times(split("PeakConcurrentPlayers", kind=kind), mine).values()) / 2 >= ENOUGH:
                    far_here, usual_here = moved(new, old, sign)
                    if far_here > look and not usual_here:  # a small group swings this far by itself
                        on.append(system)
            where = f", on {', '.join(on)}" if on else ", but on no system by itself, so more likely who plays"
            return (f"{BAD}: much worse than before" if far > bad and on else f"{LOOK}: worse than before") + where

        return work

    def beside(kind):
        """The new version against the older ones in the same half hours only, while both had players of this kind: the time
        of day and who plays then can not be the reason. Each half hour counts by the smaller side of it."""

        def work():
            crowd = split("PeakConcurrentPlayers", kind=kind)
            new_on = times(crowd, mine)
            old_on = {name: times(crowd, name) for name in older}
            both = {hour for hour in new_on if any(hour in found for found in old_on.values())}
            new_hours = sum(new_on.values()) / 2
            new_beside = sum(new_on[hour] for hour in both) / 2
            old_beside = sum(found.get(hour, 0) for found in old_on.values() for hour in both) / 2
            told = []
            for words, metric, sign in BESIDE:
                series = split(metric, kind=kind)
                new, old = times(series, mine), {name: times(series, name) for name in older}
                said = []
                every = [value for name in older for value in old[name].values()]
                if len(new) >= 3 and len(every) >= 3 and new_hours >= ENOUGH:
                    far, usual = moved(list(new.values()), every, sign)
                    said.append(f"{word_for(sign * far, FAR)} against all before" + (", as often before" if usual else ""))
                pairs = []
                for hour in both & set(new):
                    held = [(old_on[name].get(hour, 0), old[name][hour]) for name in older if hour in old[name] and old_on[name].get(hour)]
                    if held:
                        people = sum(count for count, _ in held)
                        usual = sum(count * value for count, value in held) / people
                        pairs.append((new_on[hour] * people / (new_on[hour] + people), new[hour] / usual - 1))
                if len(pairs) >= 4 and min(new_beside, old_beside) >= ENOUGH:
                    weight = sum(one for one, _ in pairs)
                    far = sum(one * value for one, value in pairs) / weight
                    error = sum((one * (value - far)) ** 2 for one, value in pairs) ** 0.5 / weight
                    sure = abs(far) > SURE * error * (len(pairs) / (len(pairs) - 1)) ** 0.5
                    chance = "" if word_for(far, FAR) == "the same" else ", hardly chance" if sure else ", may be chance"
                    said.append(f"{word_for(far, FAR)} beside them{chance}")
                told.append(f"{words}: {' and '.join(said) or NOT_YET}")
            return f"{word_for(new_hours, PLAY)}, {word_for(new_beside, PLAY)} beside older ones. " + "; ".join(told)

        return work

    def since_first():
        """The minute of the new version's first players, as Roblox writes it."""
        return min(on_it)

    def server_crashes():
        if not on_it:
            return NOT_YET
        body = {"metric": "ServerCrashCount", "granularity": "HalfHour", "filter": here}
        count = sum(numbers(api.ask({**body, "startTime": since_first(), "endTime": span["endTime"]})))
        return f"{OK}: none" if count <= 0 else f"{LOOK}: at least one, on any version" if count <= 2 else f"{BAD}: several, on any version"

    def sales():
        """Whether an hour with a sale has become rarer. Only a drop is told: this log never says how many there are."""
        if not on_it:
            return NOT_YET
        start = datetime.strptime(since_first()[:13], "%Y-%m-%dT%H").replace(tzinfo=timezone.utc) + timedelta(hours=1)
        whole = now.replace(minute=0)
        first = whole - timedelta(days=days)
        if start >= whole or first >= start:
            return NOT_YET
        body = {"metric": "ItemMonetizationRevenue", "granularity": "OneHour", "startTime": stamp(first), "endTime": stamp(whole)}
        sold = {point["time"][:13] for one in api.ask(body) for point in one.get("dataPoints") or [] if (point.get("value") or 0) > 0}
        edge = stamp(start)[:13]
        new, old = sum(hour >= edge for hour in sold), sum(hour < edge for hour in sold)
        word = against(new, round((whole - start) / timedelta(hours=1)), old, round((start - first) / timedelta(hours=1)))
        if word.startswith("too few"):
            return "too soon to compare with the days before"
        return f"{LOOK}: fewer than on the days before" if word == "fewer than before" else f"{OK}: no drop to see"

    say("### How much play this covers")
    say(f"- Played on v{version}: {word_for(new_play, PLAY) if new_play > 0 else 'no player seen on it yet'}")
    if on_it:
        last = max(everyone)
        say(f"- Players online now that are on it: {word_for(on_it.get(last, 0) / everyone[last], NOW_ON)}")
    before = ", ".join(f"v{name}" for name in sorted(older, key=lambda name: (-older[name], name))[:4])
    say(f"- Held against: {before + ' and older' * (len(older) > 4) if older else 'no version before it in these days'}")
    say("### For each hour played, against the versions before it")
    for label, metric, look, bad in RATES:
        check(label, rate(metric, look, bad))
    say("### The middle of its half hours, against the versions before it")
    for label, metric, worse, look, bad in LEVELS:
        check(label, level(metric, worse, look, bad))
    say("### By kind of device, against all half hours before it and beside the older versions in the same half hours")
    for words, kind in KINDS.items():
        check(words, beside(kind))
    try:
        # THROWAWAY: iPad memory, version by version
        say("### iPads, memory by version")
        kind = KINDS["iPads"]
        crowd, mem = split("PeakConcurrentPlayers", kind=kind), split("ClientMemoryUsagePercentageP90", kind=kind)
        base = [v for name in played for v in times(mem, name).values()]
        for name in sorted(played, key=int, reverse=True)[:8]:
            on, held = times(crowd, name), times(mem, name)
            if held:
                far = middle(list(held.values())) / middle(base) - 1
                lone = sum(v <= 1 for v in on.values()) / max(len(on), 1)
                say(f"- v{name}: {word_for(sum(on.values()) / 2, PLAY)}, {word_for(far, FAR)} than the middle of all, {'mostly' if lone > .6 else 'partly' if lone > .2 else 'seldom'} one player at a time, fullest half hour {'over nine tenths' if max(held.values()) > (90 if max(base) > 1.5 else .9) else 'over three quarters' if max(held.values()) > (75 if max(base) > 1.5 else .75) else 'under three quarters'}")
    except ApiError:
        pass
    say("### Since its first players, every version together")
    check("Server crashes", server_crashes)
    check("Sales", sales)
    return failed


def selftest():
    """No network: made up answers, every one with values that must not show."""
    now = datetime(2026, 12, 25, 12, 7, 41, tzinfo=timezone.utc)
    end = now.replace(minute=0, second=0)

    def points(values, step=HALF_HOUR):
        return [{"time": stamp(end - step * (len(values) - at)), "value": value} for at, value in enumerate(values)]

    def world(new=(31,) * 24, fail=None, worse_on=("Android",), thin=(), swings=(), **values):
        """`new`: players on v125 in the last half hours. `thin`: systems with hardly a player on it. `swings`: systems often as bad before. `values`: {metric: (each half hour on v125, on v124)}."""
        usual = {
            "ErrorCount": (3, 3), "ClientCrashCount": (0.2, 0.2), "OomUnexpectedExits": (0, 0.1), "ClientFpsP50": (57, 58),
            "ClientFpsP10": (31, 30), "ClientMemoryUsagePercentageP90": (0.61, 0.6), "ClientCpuTimeAvg": (7.13, 7.31),
            "SessionDurationSecondsP50": (433, 449), "ServerCrashCount": (0, 0), "ItemMonetizationRevenue": (4177, 4177), **values,
        }  # fmt: skip

        def call(_method, _url, _key, body=None):
            metric = body["metric"]
            if fail and metric != "PeakConcurrentPlayers":
                raise ApiError(fail)
            assert body["startTime"] < body["endTime"], body
            if metric == "ItemMonetizationRevenue":
                fresh, stale = usual[metric]
                series = [{"dataPoints": points([stale] * 60 + [fresh] * 12, timedelta(hours=1))}]
            elif metric == "ServerCrashCount":
                series = [{"dataPoints": points([usual[metric][0]])}]
            else:
                assert body["breakdown"] == ["PlaceVersion"] and body["filter"][0]["values"] == ["5"], body
                fresh, stale = (new, [31] * 124) if metric == "PeakConcurrentPlayers" else ([usual[metric][0]] * len(new), [usual[metric][1]] * 124)
                series = [
                    {"breakdowns": [{"value": name, "displayValue": "Kitty 90210"}], "dataPoints": points(list(found))}
                    for name, found in (("125", fresh), ("124", stale))
                    if found
                ] + [{"breakdowns": [], "dataPoints": points([90210])}]
                platform = [one["values"][0] for one in body["filter"] if one["dimension"] == "OperatingSystem"]
                if platform and platform[0] not in worse_on:  # nobody on it, or as before
                    series = [{**one, "dataPoints": points([57] * len(one["dataPoints"]))} for one in series[:2]]
                if platform and platform[0] in thin and metric == "PeakConcurrentPlayers":
                    series[0]["dataPoints"] = points([0.3] * len(new))
                if platform and platform[0] in swings and metric == "ClientFpsP50":
                    series[1]["dataPoints"] = points([fresh] * 60 + [stale] * 64)
            return {"done": True, "response": {"values": series}}

        return Api("1", "KEY-91357", call, lambda _: None)

    def lines(version=125, bad=0, **kind):
        out = []
        assert read(world(**kind), "5", now, 3, version, out.append) == bad, out
        text = "\n".join(out)
        left = re.sub(r"\bv12[0-9]\b|HTTP [0-9]{3}", "", text)
        assert not re.search(r"[0-9]|Kitty|KEY", left), text
        return text

    text = lines()
    assert "Played on v125: a lot of play" in text and "about half" not in text.split("Held")[0].split("now")[0], text
    assert "Held against: v124" in text and LOOK not in text and BAD not in text and NOT_YET not in text, text
    assert "Sales: ok: no drop to see" in text and "Server crashes: ok: none" in text, text
    assert "Script errors and warnings: bad: many more" in lines(ErrorCount=(31, 3))
    assert "Script errors and warnings: look: more" in lines(ErrorCount=(5, 3))
    assert "Crashes on devices: bad: many more" in lines(ClientCrashCount=(3, 0.2))
    assert "Devices out of memory: ok: none so far" in text, text
    assert "typical: bad: much worse than before, on Android\n" in lines(ClientFpsP50=(31, 58)), lines(ClientFpsP50=(31, 58))
    assert "typical: look: worse than before, but on no system by itself" in lines(ClientFpsP50=(31, 58), worse_on=())
    assert "typical: look: worse than before, but on no system by itself" in lines(ClientFpsP50=(31, 58), thin=("Android",)), "one slow computer"
    swung = lines(ClientFpsP50=(31, 58), swings=("Android",))
    assert "typical: look: worse than before, but on no system by itself" in swung and "all before, as often before" in swung, swung
    assert (
        "frame rate: much lower against all before and much lower beside them, hardly chance"
        in lines(ClientFpsP50=(31, 58)).split("- Android phones")[1].split("\n")[0]
    ), lines(ClientFpsP50=(31, 58))
    assert "frame rate: the same against" in lines(ClientFpsP50=(31, 58)).split("- iPhones")[1].split("\n")[0], lines(ClientFpsP50=(31, 58))
    assert "typical: ok: better" in lines(ClientFpsP50=(58, 31))
    assert "fullest tenth: look: worse" in lines(ClientMemoryUsagePercentageP90=(0.71, 0.61))
    assert "typical visit: look: worse" in lines(SessionDurationSecondsP50=(300, 449))
    assert "Server crashes: look" in lines(ServerCrashCount=(1, 0)) and "Server crashes: bad" in lines(ServerCrashCount=(7, 0))
    assert "Sales: look: fewer" in lines(ItemMonetizationRevenue=(0, 4177))
    assert "Sales: ok: no drop to see" in lines(ItemMonetizationRevenue=(0, 0)), "no sale before and none now is not told"
    few = lines(new=(3, 2))
    assert "hardly any play yet" in few and few.count(NOT_YET) >= len(RATES + LEVELS), few
    none = lines(version=126)
    assert "no player seen on it yet" in none and "online now" not in none, none
    assert "no version before it" in lines(version=124)
    refused = len(RATES + LEVELS) + 2 + len(KINDS)
    assert lines(fail="HTTP 403", bad=refused).count("could not be read (HTTP 403)") == refused
    print("push self test passed: only words and place versions, with much, little and no play, better, worse and refused.")


def main():
    if "--selftest" in sys.argv[1:]:
        selftest()
        return
    universe, place = os.environ.get("UNIVERSE_ID", ""), os.environ.get("PLACE_ID", "")
    key, days = os.environ.get("ROBLOX_ANALYTICS_KEY", ""), os.environ.get("DAYS") or "3"
    version = os.environ.get("VERSION", "").strip().removeprefix("v")
    if not universe.isdigit() or not place.isdigit() or not key:
        sys.exit("UNIVERSE_ID, PLACE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    if not days.isdigit() or not 1 <= int(days) <= 27:
        sys.exit("DAYS is a whole number from 1 to 27 (Roblox keeps performance numbers for 28 days).")
    if not re.fullmatch(r"[0-9]{1,6}", version):
        sys.exit("VERSION is a place version, such as 125.")

    def say(line):
        print(line, flush=True)
        path = os.environ.get("GITHUB_STEP_SUMMARY")
        if path:
            with open(path, "a", encoding="utf-8") as summary:
                summary.write(line + "\n")

    say(f"## Version {version} against the ones before it, the last {days} days, in words")
    try:
        failed = read(Api(universe, key), place, datetime.now(timezone.utc), int(days), int(version), say)
    except ApiError as error:
        sys.exit(f"The players by version could not be read ({error}).")
    if failed:
        sys.exit("Some checks could not be read: their lines are above.")


if __name__ == "__main__":
    main()
