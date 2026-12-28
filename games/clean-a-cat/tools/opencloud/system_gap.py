#!/usr/bin/env python3
"""Why new players on one system leave earlier than the rest: the same comparison with the crowd held alike (issue 4825).

health.py says that a system stands out. This says whether it still does against each other system alone, and among
players of the same source, country, age, gender or kind of device: a gap that goes away there is the crowd, one that
stays is the game or the device. Read only, with the key and the Analytics Query API of health.py. The log is public, so a
line is words: never a count, a rate or a time. The size of a gap is a word too (SIZES).

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY. SINCE, UNTIL: UTC minutes. DAYS: how many days before SINCE to hold it against.
SYSTEM: iOS unless given. `--selftest` runs without a key or the network.
"""

import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import Api, ApiError, by_key, numbers, safe, stamp  # noqa: E402

FEW, SOME = 10, 50  # as in health.py: under FEW nothing is said, under SOME the line says so
SURE = 2.0
SIZES = ((0.03, "hardly"), (0.08, "a little"), (0.15, "clearly"), (9, "far"))  # points of 100 between the two shares
LABEL = re.compile(r"[A-Za-z]+([ _-][A-Za-z]+)*")
AGE = re.compile(r"(?<=Age)[0-9]{1,2}(?![0-9])|(?<=To)[0-9]{1,2}(?![0-9])|(?<=Under)[0-9]{1,2}(?![0-9])|(?<=Over)[0-9]{1,2}(?![0-9])")
CROWDS = [
    ("where they came from", "FirstPlayAcquisitionSource"),
    ("country", "Country"),
    ("language", "Locale"),
    ("age", "AgeGroupV2"),
    ("gender", "Gender"),
    ("kind of device", "Platform"),
]
MARKS = ("2", "3", "4", "5", "6")  # playtime_v3: moved, 30 s, 1, 2 and 3 minutes


def called(name):
    return name if len(name) <= 60 and LABEL.fullmatch(AGE.sub("", name)) else "one with no name"


def gap(part, whole, other_part, other_whole):
    """(how sure, how big) the first share is over the second: standard errors and points."""
    pooled = (part + other_part) / (whole + other_whole)
    error = (pooled * (1 - pooled) * (1 / whole + 1 / other_whole)) ** 0.5
    apart = part / whole - other_part / other_whole
    return (apart / error if error else 0), apart


def size(apart):
    return next(word for edge, word in SIZES if abs(apart) < edge)


def says(part, whole, other_part, other_whole):
    if min(whole, other_whole) < FEW:
        return "too few players"
    sure, apart = gap(part, whole, other_part, other_whole)
    few = " (few players)" if min(whole, other_whole) < SOME else ""
    if abs(sure) <= SURE:
        # A gap that is big and still not sure is not the same as no gap
        return ("no clear gap" if abs(apart) < SIZES[0][0] else f"{size(apart)} {'more' if apart > 0 else 'fewer'}, not sure") + few
    return f"{size(apart)} {'more' if apart > 0 else 'fewer'}" + few


def alike(groups):
    """The gap with the crowd held alike: each group's own gap, weighed by its players (Mantel-Haenszel).
    groups: [(lost, all, others lost, others all)]. (how sure, how big) or None."""
    groups = [one for one in groups if one[1] > 0 and one[3] > 0]
    weight = sum(n * m / (n + m) for _, n, _, m in groups)
    if weight < FEW:
        return None
    apart = sum((a * m - b * n) / (n + m) for a, n, b, m in groups) / weight
    spread = sum(
        n * m * (a + b) * (n + m - a - b) / ((n + m) ** 2 * (n + m - 1)) for a, n, b, m in groups if n + m > 1
    )
    sure = sum(a - n * (a + b) / (n + m) for a, n, b, m in groups) / spread**0.5 if spread > 0 else 0
    return sure, apart


def alike_says(groups):
    found = alike(groups)
    if found is None:
        return "too few players"
    sure, apart = found
    if abs(sure) <= SURE:
        return "no clear gap left" if abs(apart) < SIZES[0][0] else f"{size(apart)} {'more' if apart > 0 else 'fewer'}, not sure"
    return f"still {size(apart)} {'more' if apart > 0 else 'fewer'}"


def read(api, spans, system, say):
    """Returns how many lines could not be read."""
    failed = 0
    kept = {}

    def wanted(cuts):
        return [{"dimension": cut, "values": values, "operation": "In"} for cut, values in cuts.items()]

    def ask(body):
        key = repr(sorted((name, repr(value)) for name, value in body.items()))
        if key not in kept:
            kept[key] = api.ask(body)
        return kept[key]

    def stayed(when, at, by, cuts):
        """{the breakdown's value: new players whose first session lasted at least `at` seconds}, whole days."""
        start, end = spans[when]
        body = {"metric": "TotalSessionsEndedInBucket", "granularity": "OneDay", "breakdown": [by]}
        body.update(startTime=stamp(start), endTime=stamp(end), filter=wanted({"SessionTimeBucket": [at], **cuts}))
        return {name: total for name, (_, total) in by_key(ask(body)).items()}

    def left(when, second, by, **cuts):
        there, later = stayed(when, "0", by, cuts), stayed(when, second, by, cuts)
        return {name: (max(count - later.get(name, 0), 0), count) for name, count in there.items() if count > 0}

    def steps(when, name, **cuts):
        start, end = spans[when]
        body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"]}
        body.update(startTime=stamp(start), endTime=stamp(end), filter=wanted({"FunnelName": [name], **cuts}))
        return by_key(ask(body))

    def answer(job):
        """(its line, whether it failed)"""
        if isinstance(job, str):
            return job, False
        label, work = job
        try:
            return f"- {label}: {work()}", False
        except ApiError as error:
            return f"- {label}: could not be read ({error})", True
        except (KeyError, TypeError, ValueError, AttributeError, IndexError, StopIteration):
            return f"- {label}: could not be read (an answer in a shape this script does not know)", True

    def versus(sides, mine=system):
        """One system against all the others together, then against each of them alone."""
        if mine not in sides:
            return "no player on it"
        part, whole = sides[mine]
        others = {name: side for name, side in sides.items() if name != mine}
        told = [f"all others {says(part, whole, sum(p for p, _ in others.values()), sum(n for _, n in others.values()))}"]
        for name, side in sorted(others.items(), key=lambda pair: -pair[1][1]):
            if side[1] >= FEW:
                told.append(f"{called(name)} {says(part, whole, *side)}")
        return f"{called(mine)} loses, against " + "; against ".join(told)

    def crowd(when, second, by, other=None):
        """The gap inside each group of a crowd, and with the crowd held alike. `other`: against this system alone."""

        def work():
            mine = left(when, second, by, OperatingSystem=[system])
            if other:
                rest = left(when, second, by, OperatingSystem=[other])
            else:
                rest = {
                    name: (max(part - mine.get(name, (0, 0))[0], 0), count - mine.get(name, (0, 0))[1])
                    for name, (part, count) in left(when, second, by).items()
                }
            both = [name for name in sorted(mine, key=lambda name: -mine[name][1]) if rest.get(name, (0, 0))[1] > 0]
            told = [f"{called(name)} {says(*mine[name], *rest[name])}" for name in both[:6] if min(mine[name][1], rest[name][1]) >= FEW]
            return f"held alike, {alike_says([(*mine[name], *rest[name]) for name in both])}" + (f" [{'; '.join(told)}]" if told else "")

        return work

    def mix(when, by):
        """Which groups are a bigger part of this system's new players than of the others'."""

        def work():
            mine, everyone = stayed(when, "0", by, {"OperatingSystem": [system]}), stayed(when, "0", by, {})
            total, whole = sum(mine.values()), sum(everyone.values())
            if min(total, whole - total) < FEW:
                return "too few players"
            told = []
            for name in sorted(everyone, key=lambda name: -everyone[name])[:8]:
                here = mine.get(name, 0)
                word = says(here, total, max(everyone[name] - here, 0), whole - total)
                if "no clear" not in word and "not sure" not in word:
                    told.append(f"{called(name)} {word}")
            return "; ".join(told) if told else "about the same as the others"

        return work

    def day_by_day(second):
        """On how many of the days, newest first, the system lost more: is it new?"""

        def work():
            start, end = spans["long"]
            told = []
            day = timedelta(days=1)
            end = end.replace(hour=0, minute=0, second=0, microsecond=0)
            while end - day >= start:
                spans[f"{end:%d}"] = (end - day, end)
                sides = left(f"{end:%d}", second, "OperatingSystem")
                part, whole = sides.get(system, (0, 0))
                rest = [side for name, side in sides.items() if name != system]
                told.append(says(part, whole, sum(p for p, _ in rest), sum(n for _, n in rest)))
                end -= day
            return "newest first: " + "; ".join(told)

        return work

    def funnel_sides(when, name, systems, **cuts):
        return {one: steps(when, name, OperatingSystem=[one], **cuts) for one in systems}

    def reached(when, name, marks, start="1", **cuts):
        """Lost between a funnel's step `start` and each later one, this system against the others and each alone."""

        def work():
            systems = [one for one in left("since", "30", "OperatingSystem")]
            sides = funnel_sides(when, name, systems, **cuts)
            told = []
            for mark in marks:
                counts = {
                    one: (max(found[start][1] - found.get(mark, ("", 0))[1], 0), found[start][1])
                    for one, found in sides.items()
                    if start in found and found[start][1] > 0
                }
                shown = next((found[mark][0] for found in sides.values() if mark in found), mark)
                told.append(f"\n  - before {safe(shown)}: {versus(counts)}")
            return "".join(told)

        return work

    def pace(when, name):
        """Average seconds of play at each step before the events stopped: is the system slower through the opening?"""

        def work():
            start, end = spans[when]
            sides = {}
            for one in (system, None):
                for metric in ("CustomEventSumValue", "CustomEventCount"):
                    cuts = {"CustomEventName": [name], **({"OperatingSystem": [one]} if one else {})}
                    body = {"metric": metric, "granularity": "OneDay", "breakdown": ["CustomField1"], "filter": wanted(cuts)}
                    body.update(startTime=stamp(start), endTime=stamp(end))
                    sides[one, metric] = {step: total for step, (_, total) in by_key(ask(body)).items()}
            told, seen = [], 0
            for step, count in sides[system, "CustomEventCount"].items():
                rest = sides[None, "CustomEventCount"].get(step, 0) - count
                if min(count, rest) < FEW:
                    continue
                seen += 1
                mine = sides[system, "CustomEventSumValue"].get(step, 0) / count
                other = (sides[None, "CustomEventSumValue"].get(step, 0) - sides[system, "CustomEventSumValue"].get(step, 0)) / rest
                ratio = mine / other if other > 0 else 1
                word = "slower" if ratio > 1.25 else "faster" if ratio < 0.8 else None
                if word:
                    told.append((mine, f"{safe(step)} {word}"))
            return ", ".join(text for _, text in sorted(told)) or ("too few" if not seen else "") or "as fast as the others at every step"

        return work

    def where(when, name, by, **cuts):
        """What an event says more often on this system than on the others (before the events stopped)."""

        def work():
            start, end = spans[when]
            sides = []
            for one in ({"OperatingSystem": [system]}, {}):
                body = {"metric": "CustomEventCount", "granularity": "OneDay", "breakdown": [by]}
                body.update(startTime=stamp(start), endTime=stamp(end), filter=wanted({"CustomEventName": [name], **cuts, **one}))
                sides.append({word: total for word, (_, total) in by_key(ask(body)).items()})
            mine, everyone = sides
            total, whole = sum(mine.values()), sum(everyone.values())
            if min(total, whole - total) < FEW:
                return "too few"
            told = []
            for word in sorted(everyone, key=lambda word: -everyone[word]):
                here = mine.get(word, 0)
                said = says(here, total, max(everyone[word] - here, 0), whole - total)
                if "no clear" not in said and "not sure" not in said:
                    told.append(f"{safe(word) if word.islower() else called(word)} {said}")
            return "; ".join(told[:12]) if told else "the same as the others"

        return work

    def levels(metric):
        def work():
            start, end = spans["since"]
            body = {"metric": metric, "granularity": "OneDay", "breakdown": ["OperatingSystem"], "startTime": stamp(start), "endTime": stamp(end)}
            values = {}
            for one in ask(body):
                found = sorted(numbers([one]))
                if found:
                    values[str(one["breakdowns"][0].get("value"))] = found[len(found) // 2]
            return "lowest first: " + ", ".join(called(name) for name in sorted(values, key=values.get)) if values else "no data"

        return work

    def average(when, metric, by, one, **cuts):
        """{the breakdown's value: the middle of its days} of a daily average, on one system or on all."""
        start, end = spans[when]
        body = {"metric": metric, "granularity": "OneDay", "breakdown": [by], "startTime": stamp(start), "endTime": stamp(end)}
        body["filter"] = wanted({"IsNewUser": ["New"], **({"OperatingSystem": [one]} if one else {}), **cuts})
        days = {str(one["breakdowns"][0].get("value")): numbers([one]) for one in ask(body)}
        return {name: sum(found) / (1 if metric == "DailyActiveUsers" else len(found)) for name, found in days.items() if found}

    def visits(when, by):
        """New players' average visit in each group of a crowd, this system against Android, and with the crowd held alike."""

        def work():
            sides = {}
            for one in (system, "Android"):
                players = average(when, "DailyActiveUsers", by, one)
                length = average(when, "AverageSessionLengthMinutes", by, one)
                sides[one] = {name: (players[name], length[name]) for name in players if players[name] >= FEW and length.get(name)}
            mine, other = sides[system], sides["Android"]
            both = sorted((name for name in mine if name in other), key=lambda name: -mine[name][0])
            if not both:
                return "too few players"

            def word(ratio):
                return "about as long" if 0.85 < ratio < 1.18 else ("much " if ratio < 0.6 or ratio > 1.67 else "") + ("shorter" if ratio < 1 else "longer")

            weight = {name: mine[name][0] * other[name][0] / (mine[name][0] + other[name][0]) for name in both}
            whole = sum(weight[name] * mine[name][1] for name in both) / sum(weight[name] * other[name][1] for name in both)
            total, other_total = sum(n for n, _ in mine.values()), sum(n for n, _ in other.values())
            told = []
            for name in both[:7]:
                part = says(mine[name][0], total, other[name][0], other_total)
                told.append(f"{called(name)}: visits {word(mine[name][1] / other[name][1])}, players {part}")
            return f"held alike, against Android visits are {word(whole)} [{'; '.join(told)}]"

        return work

    def back(metric):
        def work():
            start, end = spans["before"][0], spans["since"][1]
            body = {"metric": metric, "granularity": "OneDay", "breakdown": ["OperatingSystem"], "startTime": stamp(start), "endTime": stamp(end)}
            values = {name: total for name, (_, total) in by_key(ask(body)).items() if total > 0}
            return "lowest first: " + ", ".join(called(name) for name in sorted(values, key=values.get)) if values else "no data"

        return work

    def even():
        """For each minute mark, the step of the opening that as many players reach, on each system: the same mark at a
        later step says that the system plays faster, not that it leaves at an earlier point of the game."""
        told = []
        for mark in ("4", "5", "6", "7", "8", "9"):
            words = []
            for one in (system, "Android"):
                time_, path = steps("since", "playtime_v3", OperatingSystem=[one]), steps("since", "onboarding_v4", OperatingSystem=[one])
                share = time_[mark][1] / time_["1"][1]
                near = min((step for step in path if step.isdigit() and int(step) <= 40), key=lambda step: abs(path[step][1] / path["1"][1] - share))
                words.append(f"{called(one)} {safe(path[near][0])}")
            told.append(f"\n  - as many as play to {safe(time_[mark][0])} reach: {', '.join(words)}")
        return "".join(told)

    def jobs():
        late = ("14", "16", "24", "25", "26", "27", "28", "29", "30", "38", "39", "40", "41", "43")
        yield "### Time against steps"
        yield ("The step each minute mark stands beside", even)
        yield ("Play time since joining", reached("since", "playtime_v3", ("5", "6", "7", "8", "9", "10", "11")))
        yield ("The path since joining", reached("since", "onboarding_v4", late))
        yield ("The path since the first recap closed", reached("since", "onboarding_v4", late[4:], start="25"))
        yield ("Play time from three minutes on", reached("since", "playtime_v3", ("7", "8", "9", "10", "11"), start="6"))
        yield ("The first customer's wash", reached("since", "wash_v4", ("2", "3", "4", "5", "7", "9", "10", "11", "12"), CustomField1=["first_session"]))
        yield "### Is it who comes"
        for words, by in CROWDS[:3]:
            for when in ("since", "long"):
                yield (f"New players by {words}, {when}", visits(when, by))
        yield "### Do they come back"
        for metric in ("D1Retention", "D1RetentionRate", "Day1Retention", "AverageSessionLengthMinutes"):
            yield (metric, back(metric))
        yield "### Before the custom events stopped"
        yield ("Seconds to reach a step", pace("events", "step_time"))

    with ThreadPoolExecutor(8) as pool:  # an answer takes seconds to be made, and there are many
        for line, lost in pool.map(answer, jobs()):
            say(line)
            failed += lost
    return failed


def selftest():
    """Made up answers: the gaps are found, and none of their numbers reaches a line."""
    assert says(400, 1000, 200, 1000) == "far more"
    assert says(200, 1000, 205, 1000) == "no clear gap"
    assert says(3, 9, 1, 900) == "too few players"
    # all of the gap is the crowd: ad players leave more everywhere, and this system has more of them
    ads, friends = (400, 800, 100, 200), (20, 200, 80, 800)
    assert says(420, 1000, 180, 1000) == "far more"
    assert alike_says([ads, friends]) == "no clear gap left"
    assert alike_says([(400, 800, 60, 200), (40, 200, 80, 800)]).startswith("still")

    lines = []

    class Made:
        def ask(self, body):
            by = body["breakdown"][0]
            cuts = {one["dimension"]: one["values"][0] for one in body.get("filter") or []}
            mine = cuts.get("OperatingSystem")
            names = {"OperatingSystem": ["iOS", "Android", "Windows"], "FunnelStep": [str(step) for step in range(1, 44)]}.get(by, ["US", "BR 7313"])
            out = []
            for at, name in enumerate(names):
                value = 7313 - 111 * at if by == "FunnelStep" else 7313
                value -= 13 * int(cuts.get("SessionTimeBucket", "0")) if (mine or name) == "iOS" else 0
                value = value if mine or by != "US" else 3 * value
                cut = {"dimension": by, "value": name, "displayValue": "moved" if by == "FunnelStep" else name}
                out.append({"breakdowns": [cut], "dataPoints": [{"time": "2026-12-26T00:00:00Z", "value": value}]})
            return out

    now = datetime(2026, 12, 28, tzinfo=timezone.utc)
    assert read(Made(), windows(now - timedelta(days=2), now, 3), "iOS", lines.append) == 0, lines
    text = "\n".join(lines)
    left = re.sub(r"before \d+ seconds|P\d0|four|since", "", text, flags=re.I)
    assert not re.search(r"\d{3,}", left), left
    print("system gap self test passed: a gap of the crowd is told from one of the system, words only.")


def windows(since, until, days):
    day = timedelta(days=1)
    midnight = since.replace(hour=0, minute=0, second=0, microsecond=0)
    start = midnight if since.hour < 3 else midnight + day
    stopped = datetime(2026, 12, 25, tzinfo=timezone.utc)  # no custom event from this day on (issue 4826)
    return {
        "since": (start, until),
        "before": (start - timedelta(days=days), start),
        "long": (start - timedelta(days=12), until),
        "events": (stopped - timedelta(days=10), stopped),
    }


def main():
    if "--selftest" in sys.argv:
        return selftest()
    minute = lambda text: datetime.strptime(text, "%Y-%m-%dT%H:%M").replace(tzinfo=timezone.utc)  # noqa: E731
    now = datetime.now(timezone.utc)
    since = minute(os.environ["SINCE"])
    until = minute(os.environ["UNTIL"]) if os.environ.get("UNTIL") else now
    api = Api(os.environ["UNIVERSE_ID"], os.environ["ROBLOX_ANALYTICS_KEY"])
    system = os.environ.get("SYSTEM") or "iOS"
    print(f"## New players on {called(system)} against the rest, in words", flush=True)
    failed = read(api, windows(since, until, int(os.environ.get("DAYS") or 3)), system, lambda line: print(line, flush=True))
    print(f"({'some lines' if failed else 'no line'} could not be read)")


if __name__ == "__main__":
    main()
