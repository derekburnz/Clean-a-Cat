#!/usr/bin/env python3
"""Does the game sell, and does our own count agree with Roblox's (issue 5138)? In words.

"Nobody buys" can be a counting gap, so Roblox's own numbers (paying players, Robux spent, whole days) stand beside our custom
event purchase_step and the buying funnels. Then who plays: players who spend on Roblox at all or not, by age and by
country, and which buy prompts open and close again.

Read only, with the key and the Analytics Query API of health.py. The log is public: a line is a word, an order or a name of
ours, never a count, a rate, a time or money, and never that nothing was sold (rule 13, as in push.py).

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). DAYS: how many days back (1 to 27).
`--selftest` runs without a key or the network.
"""

import os
import re
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import BAD, FEW, LOOK, NO_DATA, NOT_GIVEN, OK, SOME, Api, ApiError, by_key, called, numbers, safe, stamp, step_order  # noqa: E402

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


def read(api, now, days, say):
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

    def steps(by, **only):
        """{the field's word: how many} of our event purchase_step (field 1 the item, 2 the step, 3 the place)."""
        wanted = [{"dimension": "CustomEventName", "values": ["purchase_step"], "operation": "In"}]
        wanted += [{"dimension": cut, "values": [value], "operation": "In"} for cut, value in only.items()]
        body = {"metric": "CustomEventCount", "granularity": "OneDay", "breakdown": [by], "filter": wanted}
        return {word: count for word, (_, count) in by_key(api.ask({**body, **span})).items() if count > 0}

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
    say("### Buy prompts (our event purchase_step)")
    check("Whether purchase_step still arrives", arrives)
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

    def one(value, *cut):
        shown = [{"dimension": "x", "value": cut[0], "displayValue": cut[-1]}] if cut else []
        return {"breakdowns": shown, "dataPoints": [{"time": stamp(now), "value": value}]}

    def lines(paid=0, granted=0, prompts=431, places=("shop",), fail=None, bad=0):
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
                values = [one(prompts, "prompt"), one(prompts - granted, "cancelled"), one(granted, "granted")]
            elif by == "CustomField3":
                values = [one(prompts, place) for place in places]
            else:
                values = [one(299, "StarterPack"), one(132, "CatPass1"), one(77, "Someone4177")]
            return {"done": True, "response": {"values": values}}

        out = []
        failed = read(Api("1", "k", call, lambda _: None), now, 7, out.append)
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
    assert "we counted a sale that Roblox does not show yet" in lines(granted=1)
    text = lines()
    assert "nearly all closed again, hardly any bought" in text and "StarterPack, then CatPass1, then one with no name" in text, text
    assert "NonSpender nearly all, Spender a few" in text and "some go on to prompt_shown" in text, text
    assert "Prompts that opened: " + NO_DATA in lines(prompts=3)
    assert "Saw the Starter Pack: nearly all" in text and "coins offer comes: hardly any" in text, text
    assert lines(fail="HTTP 403", bad=12 + len(WHO)).count("could not be read (HTTP 403)") == 12 + len(WHO)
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
    if read(Api(universe, key), datetime.now(timezone.utc), int(days), say):
        sys.exit("Some checks could not be read: their lines are above.")


if __name__ == "__main__":
    main()
