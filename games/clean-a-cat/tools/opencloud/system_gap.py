#!/usr/bin/env python3
"""Does one system lose more new players at a point of the game, or only sooner on the clock? (issue 4825)

health.py says which system stands out at the minute marks. That alone is no fault of the game: a system whose players
get through the opening faster, or whose app drops out sooner once they put it away, has fewer left at each minute and as
many at each step. This lays the minutes and the steps side by side, against every other system and against the biggest
of them, and holds the crowd alike (age, gender, device, country, source): a gap that goes away there is who comes.

Read only, with the key and the Analytics Query API of health.py. The log is public, so a line is words: never a count, a
rate or a time. How big a gap is, is a word too (SIZES), and "not sure" is a gap that chance could make.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY. SINCE: a UTC minute, read by whole days up to now. SYSTEM: Roblox's name of it (iOS, Android,
Windows, OSX, Xbox, PlayStation), or console: both consoles together against each other kind of device, step by step through
the opening, and whether each day says the same (issue 5113). `--selftest` runs without a key or the network.
"""

import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import Api, ApiError, by_key, numbers, safe, stamp  # noqa: E402

FEW, SOME = 10, 50  # as in health.py: under FEW nothing is said, under SOME the line says so
SURE = 2.0  # standard errors, as in health.py
SIZES = ((0.03, "hardly"), (0.08, "a little"), (0.15, "clearly"), (9, "far"))  # the gap between two shares
SYSTEMS = ("iOS", "Android", "Windows", "OSX", "Xbox", "PlayStation")
ALIKE = [("age", "AgeGroupV2"), ("gender", "Gender"), ("kind of device", "Platform")]  # Roblox's minute numbers split by
VISITS = [("where they came from", "FirstPlayAcquisitionSource"), ("country", "Country"), ("language", "Locale")]
JOINED = "1"
MARKS = ("4", "5", "6", "7", "8", "9", "10")  # playtime_v3: 1, 2, 3, 4, 5, 10 and 15 minutes
# onboarding_v4: Suds in the tub, the spa open, a cat taken, paid, the recap closed, the quest paid, Helpers open, hired,
# the second cat taken and paid, a play gift taken
PATH = ("8", "14", "16", "24", "25", "26", "27", "29", "30", "38", "41")
RECAP = "25"
LABEL = re.compile(r"[A-Za-z]+([ _-][A-Za-z]+)*")
AGE = re.compile(r"(?:(?<=Age)|(?<=To)|(?<=Under)|(?<=Over))[0-9]{1,2}(?![0-9])")


def called(name):
    """Roblox's own word for a group, and nothing else it might send in its place (a count beside it, for one)."""
    return name if len(name) <= 60 and LABEL.fullmatch(AGE.sub("", name)) else "one with no name"


def words(sure, apart):
    if abs(apart) < SIZES[0][0] and abs(sure) <= SURE:
        return "no clear gap"
    size = next(word for edge, word in SIZES if abs(apart) < edge)
    return f"{size} {'more' if apart > 0 else 'fewer'}" + ("" if abs(sure) > SURE else ", not sure")


def says(part, whole, other_part, other_whole):
    """Whether the first share is over the second, and by how much."""
    if min(whole, other_whole) < FEW:
        return "too few players"
    pooled = (part + other_part) / (whole + other_whole)
    error = (pooled * (1 - pooled) * (1 / whole + 1 / other_whole)) ** 0.5
    apart = part / whole - other_part / other_whole
    return words(apart / error if error else 0, apart) + (" (few players)" if min(whole, other_whole) < SOME else "")


def alike(groups):
    """The gap with the crowd held alike: each group's own gap, weighed by its players (Mantel-Haenszel).
    groups: [(lost, all, others lost, others all)]."""
    groups = [one for one in groups if one[1] > 0 and one[3] > 0]
    weight = sum(n * m / (n + m) for _, n, _, m in groups)
    if weight < FEW:
        return "too few players"
    apart = sum((a * m - b * n) / (n + m) for a, n, b, m in groups) / weight
    spread = sum(n * m * (a + b) * (n + m - a - b) / ((n + m) ** 2 * (n + m - 1)) for a, n, b, m in groups if n + m > 1)
    return words(sum(a - n * (a + b) / (n + m) for a, n, b, m in groups) / spread**0.5 if spread > 0 else 0, apart)


def length(ratio):
    much = "much " if ratio < 0.6 or ratio > 1.67 else ""
    return "about as long" if 0.85 < ratio < 1.18 else f"{much}{'shorter' if ratio < 1 else 'longer'}"


def read(api, since, now, system, say):
    """Returns how many lines could not be read."""
    day = timedelta(days=1)
    midnight = since.replace(hour=0, minute=0, second=0, microsecond=0)
    # Roblox's own numbers come by day: the day of the change counts when it came in its first three hours. The funnels are
    # read over the same days, or the minutes and the steps would not be about the same players.
    days = {"startTime": stamp(midnight if since.hour < 3 else midnight + day), "endTime": stamp(now)}
    kept = {}

    def ask(body, **cuts):
        body = {**body, "filter": [{"dimension": cut, "values": [value], "operation": "In"} for cut, value in cuts.items()]}
        key = repr(body)
        if key not in kept:
            kept[key] = api.ask(body)
        return kept[key]

    def left(second, by, **cuts):
        """{the breakdown's value: (new players gone before `second` of their first session, all of them)}"""
        body = {"metric": "TotalSessionsEndedInBucket", "granularity": "OneDay", "breakdown": [by], **days}
        there, later = (
            {name: total for name, (_, total) in by_key(ask(body, SessionTimeBucket=at, **cuts)).items()} for at in ("0", second)
        )
        return {name: (max(count - later.get(name, 0), 0), count) for name, count in there.items() if count > 0}

    everyone = left("60", "OperatingSystem")
    big = max((name for name in everyone if name != system), key=lambda name: everyone[name][1], default="")

    def steps(name, one, **cuts):
        body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"], **days}
        return by_key(ask(body, FunnelName=name, OperatingSystem=one, **cuts))

    def versus(sides):
        """The system against all the others together, then against each of them alone."""
        if system not in sides:
            return "no player on it"
        others = {name: side for name, side in sides.items() if name != system}
        told = [f"all others {says(*sides[system], *(sum(side[at] for side in others.values()) for at in (0, 1)))}"]
        for name, side in sorted(others.items(), key=lambda pair: -pair[1][1]):
            if side[1] >= FEW:
                told.append(f"{called(name)} {says(*sides[system], *side)}")
        return "against " + "; ".join(told)

    def minutes(second):
        return lambda: versus(left(second, "OperatingSystem"))

    def crowd(second, by):
        """The gap to the biggest other system with the groups of a crowd held alike, and in each group."""

        def work():
            mine, other = left(second, by, OperatingSystem=system), left(second, by, OperatingSystem=big)
            both = sorted((name for name in mine if name in other), key=lambda name: -mine[name][1])
            told = [f"{called(name)} {says(*mine[name], *other[name])}" for name in both[:6]]
            return f"held alike {alike([(*mine[name], *other[name]) for name in both])} [{'; '.join(told)}]"

        return work

    def reached(name, marks, start=JOINED, systems=None, **cuts):
        """Who never got from step `start` of a funnel to each later one, against the other systems."""

        def work():
            sides = {one: steps(name, one, **cuts) for one in systems or everyone}
            told = []
            for mark in marks:
                lost = {
                    one: (max(found[start][1] - found.get(mark, ("", 0))[1], 0), found[start][1])
                    for one, found in sides.items()
                    if start in found and found[start][1] > 0
                }
                shown = next((found[mark][0] for found in sides.values() if mark in found), "")
                told.append(f"\n  - lost before {safe(shown)}: {versus(lost)}")
            return "".join(told)

        return work

    def beside():
        """The step that about as many players reach as each minute mark. The same mark at a later step says that the
        system is further in the game by then, not that it stops at an earlier point of it."""
        told = []
        for mark in MARKS[:-1]:
            near = []
            for one in (system, big):
                time_, path = steps("playtime_v3", one), steps("onboarding_v4", one)
                share = time_[mark][1] / time_[JOINED][1]
                first = [step for step in path if step.isdigit() and int(step) <= 41]
                step = min(first, key=lambda step: abs(path[step][1] / path[JOINED][1] - share))
                near.append(f"{called(one)} {safe(path[step][0])}")
            told.append(f"\n  - {safe(time_[mark][0])}: {', '.join(near)}")
        return "".join(told)

    def visits(by):
        """New players' average visit in each group of a crowd against the biggest other system. No word on chance: Roblox
        gives an average and not how far the visits lie apart."""

        def work():
            sides = []
            for one in (system, big):
                found = []
                for metric in ("DailyActiveUsers", "AverageSessionLengthMinutes"):
                    body = {"metric": metric, "granularity": "OneDay", "breakdown": [by], **days}
                    answer = ask(body, IsNewUser="New", OperatingSystem=one)
                    found.append({str(line["breakdowns"][0].get("value")): numbers([line]) for line in answer})
                players, mean = found
                sides.append(
                    {name: (sum(n), sum(mean[name]) / len(mean[name])) for name, n in players.items() if sum(n) >= FEW and mean.get(name)}
                )
            mine, other = sides
            both = sorted((name for name in mine if name in other), key=lambda name: -mine[name][0])
            if not both:
                return "too few players"
            weight = {name: mine[name][0] * other[name][0] / (mine[name][0] + other[name][0]) for name in both}
            mine_all, other_all = (sum(weight[name] * side[name][1] for name in both) for side in sides)
            told = [f"{called(name)} {length(mine[name][1] / other[name][1])}" for name in both[:7]]
            return f"held alike {length(mine_all / other_all)} [{'; '.join(told)}]"

        return work

    def back():
        body = {"metric": "D1Retention", "granularity": "OneDay", "breakdown": ["OperatingSystem"], **days}
        body["startTime"] = stamp(now - 7 * day)
        mean = {str(one["breakdowns"][0].get("value")): numbers([one]) for one in api.ask(body)}
        mean = {name: sum(found) / len(found) for name, found in mean.items() if found}
        return "fewest first: " + ", ".join(called(name) for name in sorted(mean, key=mean.get)) if mean else "too few players"

    def pace():
        """The steps this system reaches in less or more play than the biggest other one (the event step_time)."""
        sums = {}
        for one in (system, big):
            for metric in ("CustomEventSumValue", "CustomEventCount"):
                body = {"metric": metric, "granularity": "OneDay", "breakdown": ["CustomField1"], **days}
                found = by_key(ask(body, CustomEventName="step_time", OperatingSystem=one))
                sums[one, metric] = {step: total for step, (_, total) in found.items()}
        told, seen = [], False
        for step, count in sums[system, "CustomEventCount"].items():
            other = sums[big, "CustomEventCount"].get(step, 0)
            if min(count, other) < FEW or not sums[big, "CustomEventSumValue"].get(step):
                continue
            seen = True
            mine = sums[system, "CustomEventSumValue"].get(step, 0) / count
            ratio = mine / (sums[big, "CustomEventSumValue"][step] / other)
            if not 0.9 < ratio < 1.11:
                told.append((mine, f"{safe(step)} {'sooner' if ratio < 1 else 'later'}"))
        return (", ".join(text for _, text in sorted(told)) or "at the same time at every step") if seen else "not enough data yet"

    both = (system, big)
    jobs = [
        f"The biggest other system: {called(big)}",
        "### On the clock (Roblox's own numbers, whole days)",
        *((f"Gone before {second} seconds", minutes(second)) for second in ("30", "60", "120", "180")),
        "### Is it who comes",
        *((f"Gone before {second} seconds by {by}", crowd(second, cut)) for second in ("60", "180") for by, cut in ALIKE),
        *((f"New players' visits by {by}", visits(cut)) for by, cut in VISITS),
        "### The clock beside the steps (funnels)",
        ("As many as play to a mark reach the step", beside),
        ("By minutes, since joining", reached("playtime_v3", MARKS)),
        ("By steps, since joining", reached("onboarding_v4", PATH)),
        ("By steps, since the first recap", reached("onboarding_v4", PATH[5:], RECAP)),
    ]
    for kind in ("phone", "tablet"):
        only = {"systems": both, "CustomField1": kind}
        jobs.append((f"By minutes on a {kind}", reached("playtime_v3", MARKS, **only)))
        jobs.append((f"By steps on a {kind}", reached("onboarding_v4", PATH, **only)))
        jobs.append((f"By steps on a {kind}, since the first recap", reached("onboarding_v4", PATH[5:], RECAP, **only)))
    jobs += [
        "### After the first visit, and the pace",
        ("Who comes back the next day", back),
        ("Seconds of play to reach a step (step_time, about a day behind)", pace),
    ]

    def line(job):
        """(what to print, whether it failed)"""
        if isinstance(job, str):
            return job, False
        label, work = job
        try:
            return f"- {label}: {work()}", False
        except ApiError as error:
            return f"- {label}: could not be read ({error})", True
        except (KeyError, TypeError, ValueError, AttributeError, IndexError, ZeroDivisionError):
            return f"- {label}: could not be read (an answer in a shape this script does not know)", True

    failed = 0
    with ThreadPoolExecutor(6) as pool:  # each answer takes Roblox seconds to make
        for text, lost in pool.map(line, jobs):
            say(text)
            failed += lost
    return failed


def read_console(api, since, now, days, say):
    """(issue 5113) Consoles against the other kinds of device. One system alone is often too few players there. Loss is told
    step by step, of those who reached the step before, so one bad step does not show again at every later one."""
    day = timedelta(days=1)
    kinds = ("console", "phone", "tablet", "computer", "unknown")  # field 1 of both funnels
    failed = 0

    def funnel(name, kind, start, end):
        body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"]}
        body["filter"] = [{"dimension": cut, "values": [value], "operation": "In"} for cut, value in (("FunnelName", name), ("CustomField1", kind))]
        return by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)}))

    def lost(steps, one, two):
        whole = steps.get(one, ("", 0))[1]
        return max(whole - steps.get(two, ("", 0))[1], 0), whole

    def versus(sides, one, two):
        mine, others = lost(sides["console"], one, two), {kind: lost(sides[kind], one, two) for kind in kinds[1:4]}
        told = [f"all others {says(*mine, *(sum(side[at] for side in others.values()) for at in (0, 1)))}"]
        return "; ".join(told + [f"{kind} {says(*mine, *side)}" for kind, side in others.items()])

    def crowd(count):
        return "too few" if count < FEW else "few" if count < SOME else "enough" if count < 4 * SOME else "many"

    midnight = since.replace(hour=0, minute=0)
    kept = {}

    def left(second, by="Platform", start=midnight, end=now, **cuts):
        """{the breakdown's value: (new players gone before `second` of their first session, all of them)}. Asked once."""
        key = (second, by, start, repr(cuts))
        if key not in kept:
            found = []
            for at in ("0", second):
                body = {"metric": "TotalSessionsEndedInBucket", "granularity": "OneDay", "breakdown": [by]}
                body["filter"] = [
                    {"dimension": cut, "values": [value], "operation": "In"} for cut, value in {"SessionTimeBucket": at, **cuts}.items()
                ]
                found.append(by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)})))
            there, later = found
            kept[key] = {name: (max(whole - later.get(name, ("", 0))[1], 0), whole) for name, (_, whole) in there.items()}
        return kept[key]

    def the_console(sides):
        return next((name for name in sides if "console" in name.lower()), None)

    def before(second):
        """Did consoles get worse, or the others better?"""
        sides, old = left(second), left(second, start=midnight - timedelta(days=days), end=midnight)
        return "; ".join(f"{called(name)} {says(*side, *old[name])}" for name, side in sides.items() if name in old)

    def crowd_alike(second, by):
        """Consoles against each other kind of device with the groups of a crowd held alike."""
        sides = left(second)
        mine = the_console(sides)
        if mine is None:
            return "no console player"
        groups, told = left(second, by, Platform=mine), []
        for name in (name for name in sides if name != mine and sides[name][1] >= FEW):
            other = left(second, by, Platform=name)
            told.append(f"{called(name)} {alike([(*groups[one], *other[one]) for one in groups if one in other])}")
        return "; ".join(told)

    def roblox(second):
        sides = left(second)
        mine = the_console(sides)
        if mine is None:
            return "no console player"
        others = [side for name, side in sides.items() if name != mine]
        told = [f"{called(name)} {says(*sides[mine], *side)}" for name, side in sides.items() if name != mine]
        return f"{crowd(sides[mine][1])} console players; all others {says(*sides[mine], *map(sum, zip(*others)))}; " + "; ".join(told)

    def line(label, work):
        nonlocal failed
        try:
            say(f"- {label}: {work()}")
        except ApiError as error:
            failed += 1
            say(f"- {label}: could not be read ({error})")
        except (KeyError, TypeError, ValueError, AttributeError, IndexError):
            failed += 1
            say(f"- {label}: could not be read (an answer in a shape this script does not know)")

    def path(name, last, start=JOINED):
        def work():
            sides = {kind: funnel(name, kind, since, now) for kind in kinds}
            names = {step: found[step][0] for found in sides.values() for step in found if step.isdigit()}
            steps = [step for step in sorted(names, key=int) if int(start) <= int(step) <= last]
            told = [f"{', '.join(f'{kind} {crowd(sides[kind].get(start, ("", 0))[1])}' for kind in kinds)}"]
            told += [f"\n  - lost at {safe(names[two])}: {versus(sides, one, two)}" for one, two in zip(steps, steps[1:])]
            return "".join(told)

        return work

    def daily():
        told, at = [], since
        while at < now:
            end = min(at + day, now)
            sides = {kind: funnel("playtime_v3", kind, at, end) for kind in kinds[:4]}
            told.append(f"\n  - {at:%b} {at.day}: {versus(sides, JOINED, MARKS[0])}")
            at = end
        return "".join(told)

    say("### Roblox's own numbers, whole days")
    for second in ("30", "60", "180"):
        line(f"Gone before {second} seconds", lambda second=second: roblox(second))
    for second in ("60", "180"):
        line(f"Gone before {second} seconds, each kind of device against its own days before", lambda second=second: before(second))
        for word, by in (("age", "AgeGroupV2"), ("gender", "Gender")):  # Roblox refuses the country here
            line(f"Gone before {second} seconds with {word} held alike, console against", lambda s=second, by=by: crowd_alike(s, by))
    say("### Our funnels, of those who reached the step before")
    line("By minutes, players at the start", path("playtime_v3", 8))
    line("By steps of the opening, players at the start", path("onboarding_v4", 25))
    line("Gone within the first minute, day by day", daily)
    return failed


def selftest():
    """Made up answers: a gap of the crowd and one of the clock are told from a real one, and no number reaches a line."""
    assert says(400, 1000, 200, 1000) == "far more"
    assert says(200, 1000, 205, 1000) == "no clear gap"
    assert says(11, 40, 60, 400) == "clearly more (few players)"
    assert says(11, 100, 60, 1000) == "a little more, not sure"
    assert says(3, 9, 1, 900) == "too few players"
    # All of the gap is who comes: one group leaves more on every system, and this system has more of it
    assert says(420, 1000, 180, 1000) == "far more"
    assert alike([(400, 800, 100, 200), (20, 200, 80, 800)]) == "no clear gap"
    assert alike([(400, 800, 60, 200), (40, 200, 80, 800)]) == "far more"
    assert called("Age16AndOverToUnder18") == "Age16AndOverToUnder18"
    assert called("US 7313") == called("7313") == "one with no name"

    class Made:
        """iOS has fewer left at each minute and as many at each step."""

        def ask(self, body):
            by = body["breakdown"][0]
            cuts = {one["dimension"]: one["values"][0] for one in body.get("filter") or []}
            clock = "SessionTimeBucket" in cuts or cuts.get("FunnelName") == "playtime_v3"
            names = {"OperatingSystem": ["iOS", "Android", "Windows"], "FunnelStep": [str(step) for step in range(1, 44)]}
            out = []
            for at, name in enumerate(names.get(by, ["US", "BR 7313"])):
                value = 7313 - (111 * at if by == "FunnelStep" else 0)
                late = int(cuts.get("SessionTimeBucket", 0)) + (60 * at if by == "FunnelStep" else 0)
                if clock and cuts.get("OperatingSystem", name) == "iOS":
                    value -= 7 * late
                shown = f"step_{'abcdefghij'[at % 10]}" if by == "FunnelStep" else name
                cut = {"dimension": by, "value": name, "displayValue": shown}
                out.append({"breakdowns": [cut], "dataPoints": [{"time": "2026-12-26T00:00:00Z", "value": max(value, 1)}]})
            return out

    class Empty:
        def ask(self, _):
            return []

    now = datetime(2026, 12, 28, tzinfo=timezone.utc)
    for world in (Made(), Empty()):
        lines = []
        read(world, now - timedelta(days=2), now, "iOS", lines.append)
        text = "\n".join(lines)
        assert not re.search(r"[0-9]{3,}|[0-9][.,%]", re.sub(r"before [0-9]+ seconds", "", text)), text
    lines = []
    assert read(Made(), now - timedelta(days=2), now, "iOS", lines.append) == 0, lines
    told = dict(one.split(": ", 1) for one in lines if one.startswith("- "))
    assert "Android far more" in told["- By minutes, since joining"], told
    assert "more" not in told["- By steps, since joining"], told

    class Pads(Made):
        """Consoles lose many more at the first rub and nowhere else."""

        def ask(self, body):
            by = body["breakdown"][0]
            cuts = {one["dimension"]: one["values"][0] for one in body["filter"]}
            if by not in ("FunnelStep", "Platform"):
                counts = {"US": 7313}
            elif by == "Platform":
                counts = {"Console": 7313, "Phone": 7313}
            else:
                counts = {str(step): 7313 for step in range(1, 26)}
                if cuts.get("CustomField1") == "console":
                    counts |= {step: 3137 for step in counts if int(step) >= 9}
            names = {name: f"step_{chr(96 + int(name))}" if name.isdigit() else name for name in counts}
            return [
                {
                    "breakdowns": [{"dimension": by, "value": name, "displayValue": names[name]}],
                    "dataPoints": [{"time": "2026-12-26T00:00:00Z", "value": count}],
                }
                for name, count in counts.items()
            ]

    for world in (Pads(), Empty()):
        lines = []
        assert read_console(world, now - timedelta(days=2), now, 3, lines.append) == 0, lines
        text = "\n".join(lines)
        assert not re.search(r"[0-9]{3,}|[0-9][.,%]", re.sub(r"before [0-9]+ seconds", "", text)), text
        if isinstance(world, Pads):
            opening = next(one for one in lines if "steps of the opening" in one).split("\n")
            assert [one for one in opening if "more" in one] == [one for one in opening if "at step_i:" in one] != [], opening
    print("system gap self test passed: the clock, the crowd and the steps told apart, words only.")


def main():
    if "--selftest" in sys.argv:
        return selftest()
    system = os.environ.get("SYSTEM") or "iOS"
    if system not in (*SYSTEMS, "console"):
        sys.exit(f"SYSTEM is one of {', '.join(SYSTEMS)}, console")
    try:
        since = datetime.strptime(os.environ.get("SINCE", ""), "%Y-%m-%dT%H:%M").replace(tzinfo=timezone.utc)
    except ValueError:
        sys.exit("SINCE is a UTC minute such as 2026-12-26T01:33")
    print(f"## New players on {system} since {stamp(since)}, against the other systems, in words", flush=True)
    api = Api(os.environ["UNIVERSE_ID"], os.environ["ROBLOX_ANALYTICS_KEY"])
    try:
        now, say = datetime.now(timezone.utc), lambda line: print(line, flush=True)
        days = int(os.environ.get("DAYS") or 3)
        failed = read_console(api, since, now, days, say) if system == "console" else read(api, since, now, system, say)
    except ApiError as error:
        sys.exit(f"Could not be read ({error})")
    if failed:
        sys.exit("Some lines could not be read")


if __name__ == "__main__":
    main()
