#!/usr/bin/env python3
"""Compares the ad campaigns and their pictures by how often a view becomes a tap, in words (issue 4541).

Read only, with the key and the Analytics Query API of health.py. The Actions log of this repo is public, so a line is an
order and a word (first, second, no clear difference, not enough views yet) and never a rate, a count or money. Roblox
gives no names here, so a campaign or picture is the last four characters of its id, to be matched in Ads Manager.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). From SINCE (a UTC minute such as
2026-12-25T02:57) or else the last DAYS (1 to 27). `--selftest` runs without a key or the network. `--probe` says which
questions Roblox takes and which sources of players it names, for when a line is refused.
Docs: create.roblox.com/docs/cloud/guides/advertising (Report on performance) and /cloud/guides/analytics/metrics.
"""

import os
import re
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import NO_DATA, SURE, Api, ApiError, numbers, stamp  # noqa: E402

VIEWS, TAPS = "SponsoredAdsImpressions", "SponsoredAdsClicks"
# Our lines (docs/growth/ad-test-2026-12-24.md): no result under this many views, and one beats another at about half
# again its tap rate.
MIN_VIEWS = 1000
BEATS = 1.5
FEW_VIEWS = "not enough views yet"
# Players from ads against the others: fewer than this on a side and a difference is chance.
MIN_PLAYERS = 50
LONGER, SHORTER = 1.25, 0.8
QUIET = timedelta(hours=3)  # no views this long before the newest ones: a campaign has stopped
ORDER = "first second third fourth fifth sixth seventh eighth ninth tenth".split()


def body(metric, start, end, cuts=(), granularity="None", **only):
    asked = {"metric": metric, "granularity": granularity, "startTime": stamp(start), "endTime": stamp(end)}
    if cuts:
        asked["breakdown"] = list(cuts)
    if only:
        asked["filter"] = [{"dimension": name, "values": values, "operation": "In"} for name, values in only.items()]
    return asked


def cuts_of(one):
    return {cut.get("dimension"): str(cut.get("value")) for cut in one.get("breakdowns") or []}


def from_ads(source):
    """Whether Roblox's name for where a player came from is one of its ads (sponsored, search or portal ads)."""
    return bool(re.search(r"sponsor|(?<![a-z])ads?(?![a-z])", re.sub(r"(?<=[a-z])(?=[A-Z])", " ", source), re.I))


def tails(ids):
    """{id: what the log calls it}: its last four characters, more when two share them. Only an id is ever shown."""
    named = {one for one in ids if re.fullmatch(r"[0-9a-f-]{8,40}", one, re.I)}
    size = next(size for size in range(4, 41) if len({one[-size:] for one in named}) == len(named))
    return {one: f"...{one[-size:]}" if one in named else "one with no id" for one in ids}


def apart(taps, views, other_taps, other_views):
    """How many standard errors one share is above another (two shares, z test)."""
    pooled = (taps + other_taps) / (views + other_views)
    error = (max(pooled * (1 - pooled), 0) * (1 / views + 1 / other_views)) ** 0.5
    return (taps / views - other_taps / other_views) / error if error else 0


def places(counts):
    """[(ids that share a place, whether chance is in it)] best first, and the ids with too few views.

    A place is held by the best one left and by all it does not beat by BEATS."""
    rate = {one: taps / views for one, (views, taps) in counts.items() if views >= MIN_VIEWS}
    left, found = sorted(rate, key=lambda one: (-rate[one], one)), []
    while left:
        best = left[0]
        same = [one for one in left if rate[best] == 0 or rate[best] < BEATS * rate[one]]
        chance = False
        if found:
            ahead = found[-1][0][0]
            chance = apart(*counts[ahead][::-1], *counts[best][::-1]) < SURE
        found.append((same, chance))
        left = [one for one in left if one not in same]
    return found, sorted(one for one in counts if one not in rate)


def tell_order(counts, names, say, notes=None):
    """A line for each place. `notes` adds a word behind a name."""

    def called(ids):
        return ", ".join(sorted(names[one] + (notes or {}).get(one, "") for one in ids))

    found, few = places(counts)
    for at, (same, chance) in enumerate(found):
        place = ORDER[at] if at < len(ORDER) else "further down"
        if len(found) == 1 and len(same) > 1:
            place = "no clear difference"
        elif len(found) == 1:
            place = "enough views, but nothing to compare it with yet" if few else "the only one"
        elif len(same) > 1:
            place += ", no clear difference between them"
        say(f"- {called(same)}: {place}" + (", partly chance" if chance else ""))
    if few:
        say(f"- {called(few)}: {FEW_VIEWS}")


def read(api, now, since, say):
    """Says the orders, then how players from ads do. Returns how many parts could not be read."""
    failed = 0

    def part(title, work):
        nonlocal failed
        say(f"### {title}")
        try:
            work()
        except ApiError as error:
            failed += 1
            say(f"- could not be read ({error})")
        except (KeyError, TypeError, ValueError, AttributeError):
            failed += 1
            say("- could not be read (an answer in a shape this script does not know)")

    def ads():
        counts = {}  # {(campaign, ad): [views, taps]}
        for at, metric in enumerate((VIEWS, TAPS)):
            for one in api.ask(body(metric, since, now, ("CampaignId", "AdId"))):
                cuts = cuts_of(one)
                counts.setdefault((cuts["CampaignId"], cuts["AdId"]), [0, 0])[at] += sum(numbers([one]))
        if not any(views for views, _ in counts.values()):
            say(f"- {NO_DATA}")
            return
        campaigns, pictures, hours = {}, {}, {}
        for (campaign, ad), (views, taps) in counts.items():
            for into, key in ((campaigns, campaign), (pictures, ad)):
                have = into.setdefault(key, [0, 0])
                have[0] += views
                have[1] += taps
        for one in api.ask(body(VIEWS, since, now, ("CampaignId",), "OneHour")):
            seen = [point["time"][:13] for point in one.get("dataPoints") or [] if point.get("value")]
            if seen:
                hours[cuts_of(one)["CampaignId"]] = tuple(
                    datetime.strptime(edge, "%Y-%m-%dT%H").replace(tzinfo=timezone.utc) for edge in (min(seen), max(seen))
                )
        notes = {}
        if hours:
            begun, newest = min(first for first, _ in hours.values()), max(last for _, last in hours.values())
            for campaign, (first, last) in hours.items():
                late, stopped = first - begun > QUIET, newest - last > QUIET
                said = " and ".join(word for word, true in (("began later", late), ("stopped", stopped)) if true)
                notes[campaign] = f" ({said})" if said else ""
        names, calls = tails(campaigns), tails(pictures)
        tell_order(campaigns, names, say, notes)
        if any(notes.values()):
            say("- one that began later or stopped ran at other hours than the rest, so its place is less sure")
        for campaign in sorted(campaigns, key=lambda one: names[one]):
            say(f"### Pictures in campaign {names[campaign]}")
            tell_order({ad: pictures[ad] for of, ad in counts if of == campaign}, calls, say)
        say("### All pictures together")
        tell_order(pictures, calls, say)

    def coming_back():
        source = "AcquisitionSource"
        players = {}
        for one in api.ask(body("DailyActiveUsers", since, now, (source,), "OneDay", IsNewUser=["New"])):
            for point in one.get("dataPoints") or []:
                players[cuts_of(one)[source], point["time"][:10]] = sum(numbers([{"dataPoints": [point]}]))
        back = {}
        for one in api.ask(body("ForwardD1Retention", since, now, (source,), "OneDay")):
            for point in one.get("dataPoints") or []:
                day = datetime.strptime(point["time"][:10], "%Y-%m-%d").replace(tzinfo=timezone.utc)
                if now - day >= timedelta(days=2):  # the day after it is over
                    for share in numbers([{"dataPoints": [point]}]):
                        back[cuts_of(one)[source], point["time"][:10]] = share
        whole = 100 if max(back.values(), default=0) > 1 else 1  # percentages or shares
        sides = {True: [0, 0], False: [0, 0]}  # from ads: [came back, players]
        for (name, day), share in back.items():
            count = players.get((name, day), 0)
            sides[from_ads(name)][0] += count * share / whole
            sides[from_ads(name)][1] += count
        if min(side[1] for side in sides.values()) < MIN_PLAYERS:
            say(f"- Come back the next day: {NO_DATA}")
            return
        gap = apart(*sides[True], *sides[False])
        word = "more often than" if gap > SURE else "less often than" if gap < -SURE else "no clear difference from"
        say(f"- Come back the next day: {word} other new players")

    def play_time():
        source = "FirstPlayAcquisitionSource"
        sides = {True: [0, 0], False: [0, 0]}  # from ads: [hours, players]
        for at, metric in enumerate(("TotalPlayTimeHours", "DailyActiveUsers")):
            for one in api.ask(body(metric, since, now, (source,), IsNewUser=["New"])):
                sides[from_ads(cuts_of(one)[source])][at] += sum(numbers([one]))
        if min(side[1] for side in sides.values()) < MIN_PLAYERS or not sides[False][0]:
            say(f"- Play on their first day: {NO_DATA}")
            return
        more = (sides[True][0] / sides[True][1]) / (sides[False][0] / sides[False][1])
        word = "longer than" if more > LONGER else "shorter than" if more < SHORTER else "about as long as"
        say(f"- Play on their first day: {word} other new players")

    part("Campaigns, by how often a view becomes a tap", ads)
    part("New players from ads, about two days behind", coming_back)
    part("Time played by new players from ads, about a day behind", play_time)
    return failed


def probe(api, now, since, say):
    """Which questions Roblox takes and which sources of players it names. No value and no id."""
    questions = [(metric, cuts, "None", {}) for metric in (VIEWS, TAPS) for cuts in (["CampaignId"], ["CampaignId", "AdId"])]
    questions += [
        (VIEWS, ["CampaignId"], "OneHour", {}),
        ("ForwardD1Retention", ["AcquisitionSource"], "OneDay", {}),
        ("DailyActiveUsers", ["AcquisitionSource"], "OneDay", {"IsNewUser": ["New"]}),
        ("DailyActiveUsers", ["FirstPlayAcquisitionSource"], "None", {"IsNewUser": ["New"]}),
        ("TotalPlayTimeHours", ["FirstPlayAcquisitionSource"], "None", {"IsNewUser": ["New"]}),
    ]
    for metric, cuts, step, only in questions:
        label = f"{metric} by {' and '.join(cuts)}, {step}"
        try:
            series = api.ask(body(metric, since, now, cuts, step, **only))
        except ApiError as error:
            say(f"- {label}: refused ({error})")
            continue
        named = {re.sub("[^A-Za-z ]", "", cuts_of(one).get(cuts[0], "")) for one in series} if "Source" in cuts[0] else set()
        kinds = ", ".join(f"{name} ({'ads' if from_ads(name) else 'not ads'})" for name in sorted(named))
        say(f"- {label}: taken, " + ("with data" if numbers(series) else "no data") + (f": {kinds}" if kinds else ""))


def selftest():
    """No network: made up answers, with values that must not show."""
    now = datetime(2026, 12, 27, 15, tzinfo=timezone.utc)
    since = now - timedelta(days=3)
    camps = {name: f"{name * 8}-0000-4000-8000-00000000{name}f{name}e" for name in "abcd"}

    def ad(at):
        return f"{at:08d}-0000-4000-8000-0000000{at:02d}cde"[:-4] + f"{chr(97 + at)}fed"

    def series(points, **cuts):
        return {
            "breakdowns": [{"dimension": cut, "value": value, "displayValue": "SPA 7731"} for cut, value in cuts.items()],
            "dataPoints": [{"time": stamp(when), "value": value} for when, value in points],
        }

    # (campaign, ad, views, taps)
    usual = [
        ("a", 0, 48613, 2917), ("a", 1, 51277, 1539), ("a", 2, 977, 911),
        ("b", 3, 9643, 193), ("b", 4, 9811, 187), ("c", 5, 313, 31), ("d", 6, 1693, 23), ("d", 7, 1709, 31),
    ]  # fmt: skip
    day = [now.replace(hour=0) - timedelta(days=back) for back in (3, 2, 1)]

    def world(table=usual, ads_back=0.0613, ads_hours=41.7, percent=1, few=False, fail=None):
        def call(_method, _url, _key, asked=None):
            if fail:
                raise ApiError(fail)
            metric, cuts = asked["metric"], asked.get("breakdown")
            size = 7 if few else 613
            if metric in (VIEWS, TAPS):
                if asked["granularity"] == "OneHour":
                    ends = {"a": (70, 1), "b": (70, 1), "c": (20, 1), "d": (70, 40)}
                    values = [
                        series([(now - timedelta(hours=back), 4177) for back in ends[name]], CampaignId=camps[name])
                        for name in sorted({row[0] for row in table})
                    ]
                else:
                    at = 2 if metric == VIEWS else 3
                    values = [series([(since, row[at])], CampaignId=camps[row[0]], AdId=ad(row[1])) for row in table]
            elif metric == "ForwardD1Retention":
                rates = {"SponsoredAds": ads_back, "Search": 0.1777, "Others": 0.1913}
                # yesterday's players still have today to come back: that day must not count
                values = [
                    series([(day[0], rate * percent), (day[1], None), (day[2], 0)], AcquisitionSource=name)
                    for name, rate in rates.items()
                ]
            elif metric == "DailyActiveUsers":
                assert asked["filter"][0]["values"] == ["New"]
                values = [series([(day[0], size)], **{cuts[0]: name}) for name in ("SponsoredAds", "Search", "Others")]
            else:
                values = [
                    series([(since, spent)], **{cuts[0]: name})
                    for name, spent in {"SponsoredAds": ads_hours, "Search": 88.3, "Others": 91.9}.items()
                ]
            return {"done": True, "response": {"values": values}}

        return Api("1", "KEY-91357", call, lambda _: None)

    def lines(**kind):
        out = []
        failed = read(world(**kind), now, since, out.append)
        text = "\n".join(out)
        bare = re.sub(r"\.\.\.[0-9a-f]{4}\b", "", text).replace("HTTP 401", "").replace("### ", "")
        assert not re.search(r"[0-9%$]|SPA|KEY", bare), text
        return text, failed

    text, failed = lines()
    assert failed == 0, text
    assert "- ...afae: first\n" in text, text
    assert "- ...bfbe, ...dfde (stopped): second, no clear difference between them\n" in text, text
    alone = lines(table=[("a", 0, 1013, 31), ("a", 1, 977, 3), ("b", 3, 9643, 193)])[0]
    assert "- ...afed: enough views, but nothing to compare it with yet\n- ...bfed: not enough" in alone, alone
    assert "campaign ...bfbe\n- ...dfed: the only one\n" in alone, alone
    assert "- ...cfce (began later): not enough views yet\n" in text and "less sure" in text, text
    inside = text.split("### Pictures in campaign ...afae\n")[1].split("###")[0]
    assert inside == "- ...afed: first\n- ...bfed: second\n- ...cfed: not enough views yet\n", inside
    assert "### Pictures in campaign ...bfbe\n- ...dfed, ...efed: no clear difference\n" in text, text
    assert "### All pictures together\n- ...afed: first\n- ...bfed" in text, text
    assert "next day: less often than" in text and "first day: about as long as" not in text, text
    assert "first day: shorter than" in text, text

    assert lines(percent=100)[0] == text  # a percentage reads as the same share
    text, failed = lines(ads_back=0.1888, ads_hours=307.3)
    assert "next day: no clear difference from" in text and "first day: longer than" in text, text
    text, failed = lines(table=[("a", 0, 1013, 31), ("a", 1, 1019, 19)], few=True)
    assert "...bfed: second, partly chance" in text and text.count(NO_DATA) == 2, text
    text, failed = lines(table=[("a", 0, 1013, 0), ("a", 1, 1019, 0)])
    assert "- ...afed, ...bfed: no clear difference\n" in text, text
    text, failed = lines(table=[])
    assert failed == 0 and NO_DATA in text, text
    text, failed = lines(fail="HTTP 401")
    assert failed == text.count("could not be read (HTTP 401)") == 3, text

    # what is not an id is never shown, and two ids with the same end get a longer one
    assert tails(["Cat ad 9643", camps["a"]])["Cat ad 9643"] == "one with no id"
    assert tails(["11111111-aa5678", "11111111-bb5678"])["11111111-bb5678"] == "...b5678"
    for name in ("SponsoredAds", "Sponsored", "SearchAds", "Search ads", "Portal Ads", "PORTAL_ADS", "SponsoredAd"):
        assert from_ads(name), name
    for name in ("Others", "Search", "Home", "Friends", "Leaderboard", "HomeRecommendation", "Unloaded"):
        assert not from_ads(name), name

    out = []
    probe(world(), now, since, out.append)
    probe(world(fail="HTTP 400"), now, since, out.append)
    text = "\n".join(out)
    assert "Others (not ads), Search (not ads), SponsoredAds (ads)" in text and "refused (HTTP 400)" in text, text
    assert not re.search(r"[0-9]", text.replace("HTTP 400", "").replace("ForwardD1", "")), text
    print("ads self test passed: an order and words only, in usual, close, few, empty and refused answers.")


def main():
    if "--selftest" in sys.argv[1:]:
        selftest()
        return
    universe, key = os.environ.get("UNIVERSE_ID", ""), os.environ.get("ROBLOX_ANALYTICS_KEY", "")
    if not universe.isdigit() or not key:
        sys.exit("UNIVERSE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    now, given, days = datetime.now(timezone.utc), os.environ.get("SINCE", "").strip(), os.environ.get("DAYS") or "3"
    if not days.isdigit() or not 1 <= int(days) <= 27:
        sys.exit("DAYS is a whole number from 1 to 27.")
    since = now - timedelta(days=int(days))
    if given:
        try:
            since = datetime.strptime(given.rstrip("Z"), "%Y-%m-%dT%H:%M").replace(tzinfo=timezone.utc)
        except ValueError:
            sys.exit("SINCE is a UTC minute, such as 2026-12-25T02:57.")
        if not now - timedelta(days=90) <= since <= now - timedelta(hours=2):
            sys.exit("SINCE is between 90 days and 2 hours ago.")

    def say(line):
        print(line, flush=True)
        path = os.environ.get("GITHUB_STEP_SUMMARY")
        if path:
            with open(path, "a", encoding="utf-8") as summary:
                summary.write(line + "\n")

    api = Api(universe, key)
    if "--probe" in sys.argv[1:]:
        say("## Which ad questions Roblox takes")
        probe(api, now, since, say)
        return
    say(f"## Ads since {stamp(since)}, in words")
    say("A place is shared by all that the best one there does not beat by about half. Match the ends of the ids in Ads Manager.")
    if read(api, now, since, say):
        sys.exit("Some parts could not be read: their lines are above.")


if __name__ == "__main__":
    main()
