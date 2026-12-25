#!/usr/bin/env python3
"""Compares the ad campaigns and their pictures by how often a view becomes a tap, in words (issue 4541).

Read only, from the same key and Analytics Query API as health.py. The Actions log of this repo is public, so a line is
an order and a word (first, second, no clear difference, not enough views yet) and never a rate, a count or money.
Campaigns and pictures are named by the last four characters of their id, to be matched in Ads Manager.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). SINCE (a UTC minute such as
2026-12-25T02:57) or DAYS (1 to 27) says from when. `--selftest` runs without a key or the network. `--probe` says
which questions Roblox takes and the shape of its answers.
"""

import os
import re
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I leaves this folder out
from health import NO_DATA, Api, ApiError, against, numbers, stamp  # noqa: E402

VIEWS, TAPS = "SponsoredAdsImpressions", "SponsoredAdsClicks"
# Our lines (docs/growth/ad-test-2026-12-24.md): no result under this many views, and one beats another at about half
# again its tap rate.
MIN_VIEWS = 1000
BEATS = 1.5
FEW_VIEWS = "not enough views yet"


def body(metric, start, end, cuts=(), granularity="None", **only):
    asked = {"metric": metric, "granularity": granularity, "startTime": stamp(start), "endTime": stamp(end)}
    if cuts:
        asked["breakdown"] = list(cuts)
    if only:
        asked["filter"] = [{"dimension": name, "values": values, "operation": "In"} for name, values in only.items()]
    return asked


def shape(text):
    """An id's or name's shape: every letter an x, every digit a 9."""
    return re.sub(r"[A-Za-z]", "x", re.sub(r"[0-9]", "9", str(text)))[:60]


def probe(api, now, since, say):
    """What Roblox takes and what its answers look like. No value: only shapes, source names and yes or no."""
    questions = [(metric, cuts, {}) for metric in (VIEWS, TAPS) for cuts in (["CampaignId"], ["AdId"], ["CampaignId", "AdId"])]
    questions += [
        ("ForwardD1Retention", ["AcquisitionSource"], {}),
        ("ForwardD1Retention", ["FirstPlayAcquisitionSource"], {}),
        ("DailyActiveUsers", ["IsNewUser"], {}),
        ("DailyActiveUsers", ["AcquisitionSource", "IsNewUser"], {}),
        ("DailyActiveUsers", ["FirstPlayAcquisitionSource", "IsNewUser"], {}),
        ("TotalPlayTimeHours", ["FirstPlayAcquisitionSource", "IsNewUser"], {}),
    ]
    for metric, cuts, only in questions:
        step = "None" if metric != "ForwardD1Retention" else "OneDay"
        say(f"### {metric} by {' and '.join(cuts)}")
        try:
            series = api.ask(body(metric, since, now, cuts, step, **only))
        except ApiError as error:
            say(f"- refused ({error})")
            continue
        say("- taken, " + ("with data" if numbers(series) else "no data"))
        seen = set()
        for one in series:
            for cut in one.get("breakdowns") or []:
                value, shown = str(cut.get("value")), cut.get("displayValue")
                if cut.get("dimension") in ("CampaignId", "AdId"):
                    seen.add(f"{cut['dimension']} {shape(value)}, " + ("has a name" if shown and shown != value else "no name"))
                else:
                    seen.add(f"{cut.get('dimension')} {re.sub('[0-9]', '9', value)[:40]}")
        for line in sorted(seen):
            say(f"- {line}")


def main():
    universe, key = os.environ.get("UNIVERSE_ID", ""), os.environ.get("ROBLOX_ANALYTICS_KEY", "")
    if not universe.isdigit() or not key:
        sys.exit("UNIVERSE_ID and ROBLOX_ANALYTICS_KEY must be set.")
    now = datetime.now(timezone.utc)
    api = Api(universe, key)
    probe(api, now, now - timedelta(days=3), lambda line: print(line, flush=True))


if __name__ == "__main__":
    main()
