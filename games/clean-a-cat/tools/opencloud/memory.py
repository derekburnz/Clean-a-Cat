#!/usr/bin/env python3
"""How full the game's shared memory (MemoryStore) is, and which list of NotifyService fills it (issue 5408).

Read only, started by health.yml with `memory`. The log is public, so it prints shares, bytes for each entry and the
number of entries for each user of Roblox's limit, and never how many players or entries there are.
Needs UNIVERSE_ID, PLACE_ID, ROBLOX_ANALYTICS_KEY (universe.analytics:read) and ROBLOX_PUBLISH_KEY (run-luau.sh).
Limit: 64 KB plus 1.2 KB for each user, the most at once in the last 8 days
(create.roblox.com/docs/cloud-services/memory-stores). `--selftest` runs without a key or the network.
"""
import os
import re
import subprocess
import sys

from datetime import datetime, timedelta, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # python -I leaves this folder out
from health import Api, ApiError, stamp  # noqa: E402

BASE_BYTES, USER_BYTES = 64 * 1024, 1.2 * 1024
LINE = re.compile(r"LIST\|CleanACat_(\w+)\|(-?\d+)\|(\d+)\|(\d+)\|(\d+)\|(\d+)\|(true|false)")


def lists(text):
    """The lines MemoryUse.luau printed: {list: (entries, sampled, their bytes, due, claimed)}."""
    out = {}
    for name, size, count, size_bytes, due, claimed, read in LINE.findall(text):
        if read == "true":
            size, count = int(size), int(count)
            out[name] = (max(size, count), count, int(size_bytes), int(due), int(claimed), size >= 0 or count < 100)
    return out


def due_word(text):
    """The daily messages that wait in a DataStore (switch comeBackStore): the soonest and the last, in hours."""
    found = re.search(r"DUE\|(-?\d*|\?)\|(-?\d*|\?)$", text, re.M)
    if not found or "?" in found.groups():
        return "could not be read"
    first, last = found.groups()
    if not first or not last:
        return "none"
    late = ", some are over ten minutes late" if int(first) < -10 else ""
    return f"yes, the last is due in {int(last) // 60} h{late}"


def tenth(share):
    return "under 5 percent" if share < 0.05 else f"about {round(share * 20) * 5} percent"


def say_lists(found, used, say):
    guess = {name: one[0] * one[2] / one[1] if one[1] else 0 for name, one in found.items()}
    total, entries = sum(guess.values()), sum(one[0] for one in found.values())
    for name in sorted(guess, key=lambda key: -guess[key]):
        size, count, size_bytes, due, claimed, whole = found[name]
        if not size:
            say(f"- {name}: empty")
            continue
        say(
            f"- {name}: {tenth(guess[name] / total)} of the text, {tenth(size / entries)} of the entries, "
            f"{round(size_bytes / count)} bytes an entry; of those read {tenth(due / count)} past due, {tenth(claimed / count)} claimed"
            + ("" if whole else " (its size could not be read)")
        )
    if used and entries:
        say(f"- Roblox counts about {round(used / entries, -1):.0f} bytes an entry, all lists together")
        users = (used - BASE_BYTES) / USER_BYTES
        if users > 0:
            say(f"- Entries for each user of the limit, if it is full: {entries / users:.1f}")


def say_trend(points, say):
    """Each half day's fullest moment against the fullest of all."""
    if not points:
        say("- Memory used: no numbers from Roblox")
        return 0
    most, slots = max(value for _, value in points), {}
    for when, value in points:
        key = f"{when[5:10]} {int(when[11:13]) // 6 * 6:02d}h"
        slots[key] = max(slots.get(key, 0), value)
    say("- Memory used, each six hours (UTC) against the most: " + ", ".join(f"{key} {round(value / most * 20) * 5}%" for key, value in sorted(slots.items())))
    return points[-1][1]


def diag(universe, text, now):
    """THROWAWAY: what became of the sends, and where the stored times stand, in shares."""
    from health import Tally
    for row in re.findall(r"^SPREAD\|[a-z0-9 ,.:]*$", text, re.M):
        print("- " + row)
    try:
        tally = Tally(universe, os.environ["TALLY_KEY"], now - timedelta(hours=30), now)
        for hour, rows in sorted(tally.hours.items()):
            mine = [(row, count) for row, count in rows if row[0] == "come_back"]
            total = sum(count for _, count in mine) or 1
            if mine:
                print(f"- TALLY {hour:%d %H}: " + ", ".join(f"{re.sub('[^A-Za-z_]', '', row[1])} {re.sub('[^A-Za-z_]', '', row[2])} {tenth(count / total)}" for row, count in mine))
    except ApiError as error:
        print(f"- TALLY not read ({error})")
    try:
        import errors
        api, place = Api(universe, os.environ["ROBLOX_ANALYTICS_KEY"]), os.environ["PLACE_ID"]
        start = now - timedelta(hours=24)
        counts = errors.by_hash(api, start, now, place)
        order = sorted(counts, key=lambda k: -counts[k])
        print(f"- WARN hashes over 300: {len(order) > 300}, over 1000: {len(order) > 1000}")
        tally = {}
        for one in errors.details(api, place, order[:2000], start, now):
            said = str(one.get("message") or "")
            if "NotifyService" in said or "HttpService" in said or "Http requests" in said or "HttpError" in said:
                code = re.search(r"HTTP ([45]\d\d)", said)
                known = [w for w in ("key was refused", "no Open Cloud key", "shared memory is full", "could not store when", "could not queue a daily", "could not queue an event", "no room to store", "message id", "daily message retry", "daily message refused", "HttpError", "Http requests") if w in said]
                name = f"{known} {code.group(1) if code else ''}"
                tally.setdefault(name, set()).add(str(one.get("firstSeenPlaceVersion")))
        for name, found in tally.items():
            print(f"- WARN {name}: first in {sorted(found)}")
    except ApiError as error:
        print(f"- WARN not read ({error})")


def main():
    universe, now = os.environ["UNIVERSE_ID"], datetime.now(timezone.utc)
    used = 0
    try:
        days = min(max(int(os.environ.get("DAYS") or 3), 1), 27)
        series = Api(universe, os.environ["ROBLOX_ANALYTICS_KEY"]).ask(
            {"metric": "MemoryStoreMemoryUsageBytes", "granularity": "HalfHour", "startTime": stamp(now - timedelta(days=days)), "endTime": stamp(now)}
        )
        points = sorted((point["time"], point["value"]) for one in series for point in one.get("dataPoints") or [] if isinstance(point.get("value"), (int, float)))
        used = say_trend(points, print)
    except ApiError as error:
        print(f"- Memory used: could not be read ({error})")
    # its output holds counts: only what lists() finds is used, and an error shows as its exit code
    ran = subprocess.run(["bash", os.path.join(HERE, "run-luau.sh"), "tools/opencloud/MemoryUse.luau", "latest"], capture_output=True, text=True)
    found = lists(ran.stdout)
    if not found:
        print(f"- The lists could not be read (exit code {ran.returncode})")
        sys.exit(1)
    say_lists(found, used, print)
    diag(universe, ran.stdout, now)
    print(f"- Daily messages waiting in the DataStore: {due_word(ran.stdout)}")


def selftest():
    text = "x\nLIST|CleanACat_DailyQueue|3000|200|24000|0|0|true\nLIST|CleanACat_NotifySent|1000|200|4000|0|0|true\nLIST|CleanACat_EventQueue|0|0|0|0|0|true\nLIST|CleanACat_NotifyQueue|9|9|9|9|9|false\n"
    said = []
    say_lists(lists(text), 1_000_000, said.append)
    assert said[0].startswith("- DailyQueue: about 95 percent of the text, about 75 percent of the entries, 120 bytes"), said
    assert "- EventQueue: empty" in said and not any("NotifyQueue" in one for one in said), said
    assert said[-2] == "- Roblox counts about 250 bytes an entry, all lists together", said
    assert not re.search(r"3000|4000|\b1000\b", "\n".join(said)), said
    said = []
    assert say_trend([("2026-12-30T01:00:00Z", 50), ("2026-12-30T07:00:00Z", 100)], said.append) == 100
    assert said == ["- Memory used, each six hours (UTC) against the most: 12-30 00h 50%, 12-30 06h 100%"], said
    assert due_word("x\nDUE|-30|1435\ny") == "yes, the last is due in 23 h, some are over ten minutes late"
    assert due_word("DUE||") == "none" and due_word("DUE|?|5") == due_word("") == "could not be read"
    print("memory.py: self test ok")


if __name__ == "__main__":
    selftest() if "--selftest" in sys.argv[1:] else main()
