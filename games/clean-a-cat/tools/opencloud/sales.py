#!/usr/bin/env python3
"""Does the game sell, and does our own count agree with Roblox's (issue 5138)? In words.

"Nobody buys" can be a counting gap, so Roblox's own numbers (paying players, Robux spent, whole days) stand beside our custom
event purchase_step and the buying funnels. Then who plays: players who spend on Roblox at all or not, by age and by
country, and which buy prompts open and close again.

Read only, with the key and the Analytics Query API of health.py. The log is public: a line is a word, an order or a name of
ours, never a count, a rate, a time or money, and never that nothing was sold (rule 13, as in push.py).

Roblox shows none of our custom events since 2026-12-24, so our own store counts purchase_step too (switch eventTally, issue
5154): each UTC day is read from whichever holds more, and a line says which.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read), and TALLY_KEY for our store (scope
universe-datastores.objects:read). DAYS: how many days back (1 to 27).
`--selftest` runs without a key or the network.
"""

import os
import re
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import BAD, FEW, LOOK, NO_DATA, NOT_GIVEN, OK, SOME, Api, ApiError, Tally, by_key, called, numbers, safe, stamp, step_order  # noqa: E402

# A part of the players, in words
PARTS = [(0.02, "hardly any"), (0.15, "a few"), (0.4, "some"), (0.6, "about half"), (0.9, "most"), (float("inf"), "nearly all")]
WHO = [
    ("Players by what they spend on Roblox as a whole", "UserSegmentationPlatformSpenderStatus"),
    ("Players by what they spend in this game", "UserSegmentationPayerStatus"),
    ("Players by how much they play Roblox", "UserSegmentationEngagementLevel"),
    ("Players by age", "AgeGroupV2"),
    ("Players by country", "Country"),
]
FUNNELS = ("starter_v1", "shop_v2")


OURS = re.compile(r"^\t([A-Z][A-Za-z]+[0-9]?) = [0-9]+,", re.M)  # the keys of shared/Passes.luau and shared/Products.luau


def our_keys():
    """Our own item keys (CatPass1, FinishTier2): a name with a digit shows only when it is one of these."""
    shared = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "src", "shared")
    out = {"AllPasses"}
    for name in ("Passes.luau", "Products.luau"):
        with open(os.path.join(shared, name), encoding="utf-8") as file:
            out.update(OURS.findall(file.read()))
    return out


KEYS = our_keys()


def item(name):
    return name if name in KEYS else "no place named" if name.endswith("NO_VALUE") else called(name)


def part_word(value):
    return next(word for edge, word in PARTS if value < edge)


def day_start(now, days):
    return (now - timedelta(days=days)).replace(hour=0, minute=0, second=0, microsecond=0)


def read(api, now, days, say, tally=None):
    """Says one line for each check. Returns how many could not be read."""
    failed = 0
    span = {"startTime": stamp(now - timedelta(days=days)), "endTime": stamp(now)}
    kept = {}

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

    def total(metric, granularity="OneDay"):
        if metric not in kept:
            kept[metric] = sum(numbers(api.ask({"metric": metric, "granularity": granularity, **span})))
        return kept[metric]

    def roblox_steps(by, **only):
        """Roblox's answer for our event purchase_step, a series for each word of `by`. Asked once."""
        key = (by, *sorted(only.items()))
        if key not in kept:
            wanted = [{"dimension": "CustomEventName", "values": ["purchase_step"], "operation": "In"}]
            wanted += [{"dimension": cut, "values": [value], "operation": "In"} for cut, value in only.items()]
            body = {"metric": "CustomEventCount", "granularity": "OneDay", "breakdown": [by], "filter": wanted}
            kept[key] = api.ask({**body, **span})
        return kept[key]

    def on_days(series, wanted):
        """The same series with only the points of the UTC days that `wanted` says yes to."""
        return [{**one, "dataPoints": [p for p in one.get("dataPoints") or [] if wanted(p["time"][:10])]} for one in series]

    def our_days():
        """{a UTC day: whether our own store holds more of purchase_step than Roblox}, for the days either has any."""
        if "days" not in kept:
            theirs, found = roblox_steps("CustomField2"), {}
            for back in range(days + 1):
                start = day_start(now, back)
                day = start.strftime("%Y-%m-%d")
                mine = tally.counts(start, start + timedelta(days=1), "purchase_step", "CustomField2", {}) if tally else {}
                ours, roblox = sum(mine.values()), sum(numbers(on_days(theirs, lambda at, day=day: at == day)))
                if ours > 0 or roblox > 0:
                    found[day] = ours > roblox
            kept["days"] = found
        return kept["days"]

    def steps(by, **only):
        """{the field's word: how many} of our event purchase_step (field 1 the item, 2 the step, 3 the place)."""
        own = our_days()
        theirs = on_days(roblox_steps(by, **only), lambda day: not own.get(day))
        found = {word: count for word, (_, count) in by_key(theirs).items()}
        for day in (day for day, more in own.items() if more):
            start = datetime.strptime(day, "%Y-%m-%d").replace(tzinfo=timezone.utc)
            mine = tally.counts(start, start + timedelta(days=1), "purchase_step", by, {cut: [word] for cut, word in only.items()})
            for word, count in mine.items():
                word = word or "NO_VALUE"
                found[word] = found.get(word, 0) + count
        return {word: count for word, count in found.items() if count > 0}

    def source():
        """Which of the two the lines on prompts are read from."""
        sides = set(our_days().values())
        if not sides:
            return NO_DATA
        return "our own store" if sides == {True} else "Roblox" if sides == {False} else "both, for each day the one that holds more"

    def funnel(name):
        wanted = [{"dimension": "FunnelName", "values": [name], "operation": "In"}]
        body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"], "filter": wanted}
        found = by_key(api.ask({**body, **span}))
        return [found[step] for step in sorted(found, key=step_order)]

    def books(metric, granularity="OneDay"):
        return lambda: "yes, at least one" if total(metric, granularity) > 0 else NO_DATA

    def sold():
        """Whether our own words for a sale agree with Roblox's."""
        ours = steps("CustomField2").get("granted", 0) + sum(row[1] for name in FUNNELS for row in funnel(name) if row[0] == "bought")
        theirs = total("ItemMonetizationRevenue", "OneHour") + total("PayingUsers")
        if ours > 0 and theirs > 0:
            return f"{OK}: both have a sale"
        if theirs > 0 and any((now - timedelta(days=back)).strftime("%Y-%m-%d") not in our_days() for back in range(1, max(days, 2))):
            # the funnels do not see every buy: starter_v1 has only the Starter Pack, shop_v2 only what the Shop asked for
            return f"{LOOK}: cannot be compared, a day has no purchase_step from us or from Roblox"
        if theirs > 0:
            return f"{BAD}: Roblox has a sale and we counted none"
        return f"{LOOK}: we counted a sale that Roblox does not show yet" if ours > 0 else f"{OK}: the two agree"

    def arrives():
        """Custom events can stop while the funnels go on (issue 4826). ShopTrackService sends both for one prompt."""
        shown = sum(row[1] for name in FUNNELS for row in funnel(name) if row[0] == "prompt_shown")
        if shown <= 0:
            return NO_DATA
        found = steps("CustomField2").get("prompt", 0)
        if found <= 0:
            return f"{BAD}: the funnels have prompts and purchase_step has none, so trust only the funnels"
        if not any(not word.endswith("NO_VALUE") for word in steps("CustomField3", CustomField2="prompt")):
            return f"{LOOK}: no purchase_step says where it was asked for, so the lines below can be from before it stopped"
        return f"{OK}: both have prompts"

    def prompts():
        found = steps("CustomField2")
        opened, closed, bought = (found.get(word, 0) for word in ("prompt", "cancelled", "granted"))
        if opened < FEW:
            return NO_DATA
        told = f"{part_word(closed / opened)} closed again, {part_word(bought / opened)} bought"
        return told + ("" if opened >= SOME else " (few prompts so partly chance)")

    def most(by, **only):
        def work():
            found = steps(by, **only)
            if sum(found.values()) < FEW:
                return NO_DATA
            return ", then ".join(item(word) for word in sorted(found, key=lambda word: (-found[word], word))[:8])

        return work

    def ends(name):
        def work():
            row = funnel(name)
            if not row or row[0][1] < FEW:
                return NO_DATA
            told = [f"{part_word(after[1] / before[1])} go on to {safe(after[0])}" for before, after in zip(row, row[1:]) if before[1] > 0]
            return ", then ".join(told) if told else "no step after the first"

        return work

    def reached(name, step):
        """How many of the new players got as far as one step of a funnel. Both are counted once for a save."""

        def work():
            joined, there = funnel("playtime_v3"), [row for row in funnel(name) if row[0] == step]
            if not joined or joined[0][1] < FEW:
                return NO_DATA
            return part_word((there[0][1] if there else 0) / joined[0][1]) + ("" if joined[0][1] >= SOME else ", few players so partly chance")

        return work

    def crowd(by):
        def work():
            body = {"metric": "DailyActiveUsers", "granularity": "OneDay", "breakdown": [by]}
            found = {word: count for word, (_, count) in by_key(api.ask({**body, **span})).items() if count > 0}
            whole = sum(found.values())
            if whole < FEW:
                return NO_DATA
            top = sorted(found, key=lambda word: (-found[word], word))[:6]
            return ", ".join(f"{called(word)} {part_word(found[word] / whole)}" for word in top)

        return work

    say("### Is anything sold")
    check("A player who paid, on Roblox's books (whole days, about a day behind)", books("PayingUsers"))
    check("Robux spent, on Roblox's books (the same hour)", books("ItemMonetizationRevenue", "OneHour"))
    check("Our own count against Roblox's", sold)
    def probe():
        out = []
        for name, unit in (("ItemMonetizationRevenue", "OneHour"), ("PayingUsers", "OneDay")):
            live = datetime(2026, 12, 29, 23, tzinfo=timezone.utc)
            seen = [datetime.strptime(p["time"][:13], "%Y-%m-%dT%H").replace(tzinfo=timezone.utc) for one in api.ask({"metric": name, "granularity": unit, **span}) for p in one.get("dataPoints") or [] if (p.get("value") or 0) > 0]
            out.append(f"{name}: before the count went live {'yes' if any(at < live for at in seen) else 'no'}, after {'yes' if any(at > live for at in seen) else 'no'}")
            if unit == "OneHour":
                left, done = set(), set()
                for at in (at for at in seen if at > live):
                    near, shut, got = (tally.counts(at - timedelta(hours=1), at + timedelta(hours=2), "purchase_step", "CustomField1", {"CustomField2": [w]}) for w in ("prompt", "cancelled", "granted"))
                    left |= {item(k) for k in near if near[k] > shut.get(k, 0)}
                    done |= {item(k) for k in got}
                out.append(f"near a sale: not closed {', '.join(sorted(left)) or 'no item'}, bought in ours {', '.join(sorted(done)) or 'no item'}")
        t0, t1 = now - timedelta(days=days), now
        for cut in ("CustomField1", "CustomField3"):
            out.append(f"bought in ours, {'item' if cut[-1] == '1' else 'place'}: " + (", ".join(sorted(item(k) for k in tally.counts(t0, t1, "purchase_step", cut, {"CustomField2": ["granted"]}))) or "no word"))
            out.append(f"bought in Roblox's events, {'item' if cut[-1] == '1' else 'place'}: " + (", ".join(sorted(item(k) for k, (_, n) in by_key(roblox_steps(cut, CustomField2="granted")).items() if n > 0)) or "no word"))
        for by in ("ProductId", "ProductType", "ItemId", "ItemType"):
            try:
                got = by_key(api.ask({"metric": "ItemMonetizationRevenue", "granularity": "OneHour", "breakdown": [by], **span}))
                out.append(f"{by}: " + (", ".join(sorted(called(k) for k, (_, n) in got.items() if n > 0)) or "no word"))
            except ApiError as error:
                out.append(f"{by}: refused")
        return "; ".join(out)

    if tally:
        check("Probe", probe)
    say("### Buy prompts (our event purchase_step)")
    check("Whether purchase_step still arrives", arrives)
    check("Read from", source)
    check("Prompts that opened", prompts)
    check("Opened most for", most("CustomField1", CustomField2="prompt"))
    check("Closed again most for", most("CustomField1", CustomField2="cancelled"))
    check("Asked for from", most("CustomField3", CustomField2="prompt"))
    say("### Do new players see an offer at all")
    check("Still playing at three minutes, when the coins offer comes", reached("playtime_v3", "played_3m"))
    check("Saw the Starter Pack", reached("starter_v1", "ad_seen"))
    say("### The buying funnels, step by step")
    for name in FUNNELS:
        check(name, ends(name))
    say("### Who plays")
    for label, by in WHO:
        check(label, crowd(by))
    return failed


def selftest():
    """No network: made up answers, every one with values that must not show."""
    now = datetime(2026, 12, 25, 12, 7, tzinfo=timezone.utc)

    def one(value, *cut, days=(0,)):
        shown = [{"dimension": "x", "value": cut[0], "displayValue": cut[-1]}] if cut else []
        return {"breakdowns": shown, "dataPoints": [{"time": stamp(now - timedelta(days=back)), "value": value} for back in days]}

    def lines(paid=0, granted=0, prompts=431, places=("shop",), fail=None, bad=0, tally=None, days=range(8)):
        def call(method, url, key, body=None):
            if fail:
                raise ApiError(fail)
            metric, by = body["metric"], (body.get("breakdown") or [""])[0]
            if metric in ("PayingUsers", "ItemMonetizationRevenue"):
                values = [one(paid)]
            elif metric == "FunnelUserTotalCount":
                values = [one(4177, "1", "ad_seen"), one(733, "2", "prompt_shown"), one(granted, "3", "bought")]
            elif metric == "DailyActiveUsers":
                values = [one(3911, "NonSpender"), one(217, "Spender")]
            elif by == "CustomField2":
                values = [one(count, word, days=days) for word, count in (("prompt", prompts), ("cancelled", prompts - granted), ("granted", granted))]
            elif by == "CustomField3":
                values = [one(prompts, place, days=days) for place in places]
            else:
                values = [one(count, word, days=days) for word, count in (("StarterPack", 299), ("CatPass1", 132), ("Someone4177", 77))]
            return {"done": True, "response": {"values": values}}

        out = []
        failed = read(Api("1", "k", call, lambda _: None), now, 7, out.append, tally)
        assert failed == bad, (failed, out)
        text = "\n".join(out)
        rest = re.sub(r"starter_v1|shop_v2|HTTP 403|CatPass1", "", text)
        assert not re.search(r"[0-9]", rest), f"a number got out: {text}"
        return text

    quiet = lines()
    assert "Our own count against Roblox's: ok: the two agree" in quiet and quiet.count("books (whole days, about a day behind): " + NO_DATA) == 1, quiet
    assert not re.search(r"\bnone\b|nothing|no sale", quiet), "that nothing was sold is never told"
    assert "still arrives: ok: both have prompts" in quiet, quiet
    assert "the funnels have prompts and purchase_step has none" in lines(prompts=0)
    assert "no purchase_step says where" in lines(places=("CUSTOM_NO_VALUE",))
    assert "both have a sale" in lines(paid=99, granted=1)
    assert "Roblox has a sale and we counted none" in lines(paid=99)
    for days in ((), (0,), (0, 1, 2, 4, 5, 6, 7)):  # purchase_step missing, on all days or one
        assert "Roblox's: look: cannot be compared, a day has no purchase_step" in lines(paid=99, days=days)
    assert "we counted a sale that Roblox does not show yet" in lines(granted=1)
    text = lines()
    assert "nearly all closed again, hardly any bought" in text and "StarterPack, then CatPass1, then one with no name" in text, text
    assert "NonSpender nearly all, Spender a few" in text and "some go on to prompt_shown" in text, text
    assert "Prompts that opened: " + NO_DATA in lines(prompts=3, days=(0,))
    assert "Saw the Starter Pack: nearly all" in text and "coins offer comes: hardly any" in text, text
    assert lines(fail="HTTP 403", bad=13 + len(WHO)).count("could not be read (HTTP 403)") == 13 + len(WHO)

    # our own count (issue 5154): Roblox has none, has more on the same day, or has other days
    def store(hour, rows):
        def call(method, url, key, body=None):
            if not url.endswith("/data-stores/EventTally_v1/entries/" + hour):
                raise ApiError("HTTP 404")
            return {"value": {"counts": rows}}

        return Tally("1", "k", day_start(now, 7), now, call, lambda _: None)

    rows = {
        "purchase_step|DoubleCoins|prompt|other|": 613,
        "purchase_step|DoubleCoins|cancelled|other|": 612,
        "purchase_step|DoubleCoins|granted|other|": 1,
        "purchase_step|CatPass1|prompt|shop|": 97,
        "purchase_step|Lou|prompt||": 31,
        "shop_tab|Codes|went_to||": 9643,
    }
    text = lines(prompts=0, days=(), tally=store("2026-12-24T03", rows))
    assert "Read from: our own store\n" in text and "most closed again, hardly any bought" in text, text
    text = lines(prompts=5, paid=99, days=(0,), tally=store("2026-12-25T09", rows))
    assert "Read from: our own store" in text and "both have a sale" in text, text
    assert "Opened most for: DoubleCoins, then CatPass1, then Lou\n" in text and "Closed again most for: DoubleCoins\n" in text, text
    assert "Asked for from: other, then shop, then no place named\n" in text, text
    assert "Read from: Roblox\n" in lines(prompts=9999, tally=store("2026-12-25T09", rows))
    assert "Read from: both, for each day the one that holds more\n" in lines(prompts=500, days=(0, 2), tally=store("2026-12-24T03", rows))
    assert "Read from: " + NO_DATA in lines(prompts=0, days=())
    print("sales self test passed: words, orders and our own names only, with sales, none, one side only and refused.")


def main():
    if "--selftest" in sys.argv[1:]:
        selftest()
        return
    universe, key, days = os.environ.get("UNIVERSE_ID", ""), os.environ.get("ROBLOX_ANALYTICS_KEY", ""), os.environ.get("DAYS") or "3"
    if not universe.isdigit() or not key:
        sys.exit("UNIVERSE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    if not days.isdigit() or not 1 <= int(days) <= 27:
        sys.exit("DAYS is a whole number from 1 to 27.")

    def say(line):
        print(line, flush=True)
        path = os.environ.get("GITHUB_STEP_SUMMARY")
        if path:
            with open(path, "a", encoding="utf-8") as summary:
                summary.write(line + "\n")

    say(f"## Does the game sell, the last {days} days, in words")
    now, tally, unread = datetime.now(timezone.utc), None, 0
    try:
        tally = Tally(universe, os.environ.get("TALLY_KEY", ""), day_start(now, int(days)), now)
    except ApiError as error:
        unread = 1
        say(f"- Our own count of the prompts: could not be read ({error})")
    if unread + read(Api(universe, key), now, int(days), say, tally):
        sys.exit("Some checks could not be read: their lines are above.")


if __name__ == "__main__":
    main()
