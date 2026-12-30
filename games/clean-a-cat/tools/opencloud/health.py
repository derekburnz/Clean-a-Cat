#!/usr/bin/env python3
"""Reads how healthy a game is from Roblox's Analytics Query API and says it in words (issue 4362).

Read only. The Actions log of this repo is public, so a line is a word (ok, look, bad, not enough data yet, not
given yet) and never a value: no player count, rate, time or share, and no error text from Roblox. The only numbers printed are
a place version (v118), which the repo names anyway, an HTTP or error code and the days asked for.

Needs UNIVERSE_ID and ROBLOX_ANALYTICS_KEY (scope universe.analytics:read). DAYS: how many days back (1 to 27).
Docs: create.roblox.com/docs/cloud/guides/analytics. `--selftest` runs without a key or the network. `--probe` asks a
few metrics in several shapes and says which ones Roblox takes, for when a line is refused (issue 4397).

SINCE (a UTC minute such as 2026-12-25T02:57) reads the new players instead (issue 4472): how first sessions since then
and how far they get, against the DAYS before it. The funnels arrive the same day (seen 2026-12-25); sessions, joins and
custom events come about a day late. For the events we count ourselves (issue 4826, Tally) it reads our own store when that
holds more than Roblox does; that needs TALLY_KEY (scope universe-datastores.objects:read). It also says who leaves first (issue 4693) and which Shop tabs are viewed and tapped
(issue 4610), and which new players come back the next day (issue 5300, only in our own store).
"""

import http.client
import json
import os
import random
import re
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

BASE = "https://apis.roblox.com/analytics-query-api/"
OK, LOOK, BAD = "ok", "look", "bad"
NO_DATA = "not enough data yet"  # none, or too few plays for a share: the log does not say which

# Roblox refuses its performance numbers for a game it does not offer them for yet; its performance guide says when it
# does. That refusal is about the universe and nothing in the question (probe run, issue 4397), so it is no fault here.
NOT_GIVEN = "Roblox does not give this for the game yet"

# Fewer players than this (a player counts once a day) and a share means nothing: one crash would read as bad.
MIN_PLAYERS = 50
# Fewer players at a funnel's first step than this and its biggest drop is chance.
MIN_FUNNEL = 50

# (what it says, metric, the worst day is the "low" or "high" one, look past, bad past)
LEVELS = [
    ("Frame rate on devices, typical", "ClientFpsP50", "low", 40, 25),
    ("Frame rate on devices, slowest tenth", "ClientFpsP10", "low", 20, 12),
    ("Memory on devices, fullest tenth", "ClientMemoryUsagePercentageP90", "high", 80, 92),
    ("Server frame rate, slowest tenth", "ServerFrameRateP10", "low", 50, 30),
]
# Events for each player a day: (what it says, metric, look past, bad past)
PER_PLAYER = [
    ("Crashes on devices", "ClientCrashCount", 0.03, 0.08),
    ("Devices out of memory", "OomUnexpectedExits", 0.03, 0.08),
]
# The wash funnel under both names: builds with the switch sprayFirst on send wash_v4 (issue 4360).
WASHES = ("wash_v3", "wash_v4")
# The main quests funnel under each name: goals_v3 runs while the switch crateGoalGone is on (issue 4592), without
# goals_v2's open_more_crates. A player is in the one that ran as they met their first quest. goals_v2 counts a quest when it
# is claimed, goals_v3 when it is finished (issue 4612), so only goals_v2 can show a wash paid and the quest not counted.
# goals_v4 is the ten short quests of the switch questTen (issue 4759), counted as goals_v3 counts; goals_v3 stops as it starts.
GOALS = ("goals_v2", "goals_v3", "goals_v4")
# The Shop funnel under both names: shop_v2 runs while the switch shopFunnelV2 is on (issue 4711). shop_v1's prompt_shown
# reads too high: it also counted prompts from outside the Shop.
SHOPS = ("shop_v1", "shop_v2")
# The onboarding funnel under both names. The first 25 steps are the same (OnboardingV4Rules).
RECAP_STEP, PAID_STEP, HIRED_STEP = "25", "26", "29"  # onboarding_v4's own numbers (OnboardingV4Rules)
ONBOARDINGS = ("onboarding_v3", "onboarding_v4")
# The funnels the game sends (library/areas/growth/playbooks/funnels.md). Two names: one or the other runs.
FUNNELS = [
    ("onboarding_v3", "onboarding_v4"),  # v4 in its place with the switch onboardingV4 on (issue 4601)
    GOALS,
    ("quest_steps_v1",),  # inside each of the ten quests (switch questSteps, issue 5135)
    ("playtime_v3",),
    ("visit_v1",),
    WASHES,
    ("return_v2",),
    SHOPS,
    ("starter_v1",),
    ("event_v1",),
]

# The new players read (SINCE). The first two lines are red and fine in library/areas/growth/benchmark-sheet.md (first
# play bounce, 61 to 180 s), set there before any data. Shares of first sessions the player ended: look past, bad past.
FIRST_MINUTE = (0.15, 0.30)
FIRST_THREE = (0.15, 0.25)
# Our own lines, set before any data was read: the share of players at a funnel step who never reach the next one.
DEEP = False  # THROWAWAY
ONE_STEP = (0.10, 0.20)
LOADING = (0.05, 0.15)  # of all sessions: left before the save loaded
TEN_SECONDS = (0.05, 0.15)  # of first sessions: gone in the first 10 seconds
FAR_AWAY = (0.05, 0.20)  # of all leaves: far from the spa. Under the first is hardly any, over the second is many
SAVE_ERRORS = (0.01, 0.05)  # of the save store's answers
# Issue 4723's pass mark, set before its data: of the players who washed the first cats, the share who never hire Jo. Up to
# the first the lit Helpers button works, past the second it does not, between them it is read again a day later.
HIRE_JO, HIRE_JO_PLAYERS = (0.47, 0.52), 200
FEW, SOME = 10, 50  # under FEW nothing is said, under SOME the line says that chance is in it
SURE = 2.0  # how many standard errors apart two shares are before one is called more or fewer
TIME_LEFT = ("0_15s", "15_60s", "1_5m", "5_30m", "30m_2h", "2h_up")  # BuildWaitRules.BANDS
# LeaveRules.BANDS. The first minute is two bands since issue 4827; builds before it send both as OLD_MINUTE.
FIRST_TEN, OLD_MINUTE = "0_10s", "0_1m"
MINUTE_BANDS = (FIRST_TEN, "10_60s", OLD_MINUTE)
BANDS = (*MINUTE_BANDS, "1_3m", "3_5m", "5_10m", "10_20m", "20_40m", "40m_up")
# onboarding_v3 (TelemetryRules) up to the first customer's recap; its list is frozen, a change is a new name.
OPENING = (
    "joined loaded truck_arrived box_landed box_opened kitten_out suds_picked_up suds_in_tub suds_first_scrub "
    "suds_mud_off suds_brushed suds_photo suds_named"
).split()
FIRST_CUSTOMER = (
    "spa_opened customer_at_door cat_taken cat_in_tub cat_mud_off cat_foamed cat_rinsed cat_brushed cat_bow cat_photo"
).split()


# Steps of playtime_v3 (TelemetryRules.PLAYTIME_V3_MARKS) by number: joined, then so many minutes played.
JOINED, ONE_MINUTE, THREE_MINUTES, FIVE_MINUTES, TEN_MINUTES = "1", "4", "6", "8", "9"
PACE = ("played_3m", "played_5m", "played_10m", "played_15m", "played_30m", "played_1h")
DEVICES = ("phone", "tablet", "computer", "console")  # field 1 of playtime_v3
AD_WORDS = ("spa", "cats", "style", "other")  # field 2 of it while adWord is on (AdWordRules.WORDS), "none" without one


# Who leaves first (issue 4693). Roblox's own numbers, so they also hold players who left before our first event.
# TotalSessionsEndedInBucket: how many new players' first sessions lasted at least so many seconds, in steps of 30. Its name
# says ended, but each step holds fewer than the one before it and the first the most (probe, 2026-12-28): it is who is
# still there, so who left is the difference. Red and fine for the first minute: benchmark-sheet.md, first play bounce.
START, HALF_MINUTE, MINUTE = "0", "30", "60"
SPLITS = [  # (what it says, Roblox's breakdown)
    ("kind of device", "Platform"),
    ("system", "OperatingSystem"),
    ("age", "AgeGroupV2"),
    ("gender", "Gender"),
]
MOVED, HALF_MINUTE_STEP = "2", "3"  # playtime_v3's: the first input, 30 seconds played
NEW = {"IsNewUser": ["New"]}
SHORT_VISITS = 0.6  # a country's visits are short under this share of everyone's average
# The custom events whose newest day is named: they stopped arriving once with nothing in the log to show it (issue 4686).
ARRIVING = ("session_end", "step_time", "quit_point", "shop_visit")
# The events our own store counts too (EventTallyRules.EVENTS; the self test holds the two together).
TALLIED = ("session_end", "leave_where", "quit_point", "quit_when", "shop_visit", "shop_tab", "shop_tap", "purchase_step", "come_back", "notify_join", "step_time", "return_who")
NEXT_DAY = (  # the words of a first day in return_who (ReturnWhoRules.words), and how a line says them
    ("under_3m", "played under three minutes"),
    ("3_10m", "played three to ten minutes"),
    ("over_10m", "played over ten minutes"),
    ("gift", "daily gift claimed"),
    ("no_gift", "daily gift not claimed"),
    ("helper", "helper hired"),
    ("no_helper", "no helper hired"),
)

# What a refusal is about: these words are looked for in Roblox's answer and only they are printed, never its text.
REASONS = (
    "granularity breakdown dimension filter metric starttime endtime retention required missing invalid supported "
    "unsupported permission budget limit place universe series"
).split()
# Roblox's own error codes (the guide's table), the only ones printed.
CODES = (1000, 2000, 2001, 2002, 3000)


class ApiError(Exception):
    """A failed read. Its text is a code and words from REASONS, never Roblox's own text."""


def refusal(status, answer):
    """"HTTP 400, code 2001, about granularity": what a refusal (its status and body) may show in the log."""
    said = f"HTTP {status}"
    text = answer.decode("utf-8", "replace").lower() if isinstance(answer, bytes) else ""
    codes = [code for code in CODES if re.search(rf'"code"\s*:\s*"?{code}\b', text)]
    if codes:
        said += f", code {codes[0]}"
    words = [word for word in REASONS if re.search(rf"\b{word}s?\b", text)]
    return said + (f", about {' '.join(words)}" if words else "")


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
        try:
            answer = error.read(20000)
        except (OSError, http.client.HTTPException):
            answer = b""
        raise ApiError(refusal(error.code, answer)) from None
    except (OSError, http.client.HTTPException, ValueError):  # no network, a dropped line, half an answer
        raise ApiError("no answer") from None


BUSY = ("HTTP 429", "HTTP 500", "HTTP 502", "HTTP 503", "HTTP 504", "no answer")


class Api:
    def __init__(self, universe, key, call=send, wait=time.sleep):
        self.universe, self.key, self.call, self.wait = universe, key, call, wait

    def patient(self, method, url, body=None):
        """One call, tried again when the server is busy. Reads that run at once share one limit (HTTP 429), so those waits
        are longer, more of them, and never the same for two reads."""
        for attempt in range(6):
            try:
                return self.call(method, url, self.key, body)
            except ApiError as error:
                many = str(error).startswith("HTTP 429")
                if attempt >= (5 if many else 2) or not str(error).startswith(BUSY):
                    raise
                self.wait(15 * (attempt + 1) + random.uniform(0, 15) if many else 5 * (attempt + 1))

    def ask(self, body):
        """One query, polled until it is done. Its list of series."""
        reply = self.patient("POST", f"{BASE}v1/universes/{self.universe}/metrics", body)
        for tries in range(20):
            if reply.get("done"):
                break
            self.wait(min(tries + 1, 3))
            reply = self.patient("GET", BASE + str(reply.get("path", "")).lstrip("/"))
        if not reply.get("done"):
            raise ApiError("still running")
        if reply.get("error"):
            raise ApiError(refusal(200, json.dumps(reply["error"]).encode()))
        return (reply.get("response") or {}).get("values") or []


class Tally:
    """Our own count of a few custom events (switch eventTally, issue 4826, src/shared/EventTallyRules.luau): one entry of our
    store for each UTC hour, a count for each "name|field 1|field 2|field 3|device"."""

    STORE = "EventTally_v1"
    CUTS = {"CustomField1": 1, "CustomField2": 2, "CustomField3": 3, "Platform": 4}

    def __init__(self, universe, key, start, end, call=send, wait=time.sleep):
        """Reads every hour from `start` to `end`. An hour with no entry had nothing to count."""
        url = f"https://apis.roblox.com/cloud/v2/universes/{universe}/data-stores/{self.STORE}/entries/"

        def fetch(hour):
            for attempt in range(4):
                try:
                    return (call("GET", url + hour.strftime("%Y-%m-%dT%H"), key).get("value") or {}).get("counts") or {}
                except ApiError as error:
                    if str(error).startswith("HTTP 404"):
                        return {}
                    if attempt == 3 or not str(error).startswith(("HTTP 429", "HTTP 5", "no answer")):
                        raise
                    wait(10 * (attempt + 1))

        first = start.replace(minute=0, second=0, microsecond=0)
        hours = [first + timedelta(hours=at) for at in range(int((end - first) / timedelta(hours=1)) + 1)]
        with ThreadPoolExecutor(4) as pool:
            found = zip(hours, pool.map(fetch, hours))
            # a row that is not five words is the one for rows past MAX_ROWS
            self.hours = {
                hour: [(row.split("|"), count) for row, count in rows.items() if row.count("|") == 4]
                for hour, rows in found
                if rows
            }

    def counts(self, start, end, name, by, only):
        """{the word of `by`: how many} of one event from the hour of `start` up to `end`, as Roblox would answer it."""
        out = {}
        for hour, rows in self.hours.items():
            if start <= hour < end:
                for row, count in rows:
                    if row[0] == name and all(row[self.CUTS[cut]] in words for cut, words in only.items()):
                        out[row[self.CUTS[by]]] = out.get(row[self.CUTS[by]], 0) + count
        return out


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


def group_word(steps):
    """Whether real group joins reach the server (group_v1: 1 shown, 2 tapped, 3 joined; issue 4551)."""
    shown, tapped, joined = (steps.get(step, ("", 0))[1] for step in ("1", "2", "3"))
    if joined > 0:
        return f"{OK}: real joins are arriving"
    if tapped >= FEW:
        return f"{BAD}: players tap Join and no join arrives, turn groupAsk off"
    if tapped > 0:
        return f"{LOOK}: a few taps and no join yet, read again later"
    return f"{LOOK}: shown, no tap yet" if shown > 0 else NO_DATA


# The shape of our own step names: scrubbed, min_5, played_30s, wash20, cat_2_done. No space, no capital, no number over 99.
STEP_NAME = re.compile(r"[a-z]+[0-9]{0,2}(_([a-z]+[0-9]{0,2}|[0-9]{1,2}[smh]?))*")


def safe(name):
    """A step's own name, and nothing else Roblox might send in its place (a count beside it, for one)."""
    return name if len(name) <= 40 and STEP_NAME.fullmatch(name) else "a step with no name"


# Words with capitals, ours or Roblox's: a Shop tab or item, a device, a country, an age group, a size of memory. A number
# shows only where Roblox's own names have one (Age16AndOverToUnder18, 2GBTo4GB): a count beside a name never fits.
LABEL = re.compile(r"[A-Za-z]+([ _-][A-Za-z]+)*")
NUMBERED = re.compile(r"(?<=Age)[0-9]{1,2}(?![0-9])|(?<=To)[0-9]{1,2}(?![0-9])|(?<=Under)[0-9]{1,2}(?![0-9])|(?<=Over)[0-9]{1,2}(?![0-9])|^[0-9]{1,2}(?=GB)")


def called(name):
    return name if len(name) <= 60 and LABEL.fullmatch(NUMBERED.sub("", name)) else "one with no name"


def middle(values):
    return sorted(values)[len(values) // 2]


def read(api, now, days, say, place=""):
    """Says one line for each check. Returns how many could not be read."""
    failed = 0
    span = {"startTime": stamp(now - timedelta(days=days)), "endTime": stamp(now)}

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
        except (KeyError, TypeError, ValueError, AttributeError):
            failed += 1
            say(f"- {label}: could not be read (an answer in a shape this script does not know)")

    def versions():
        hours = {"startTime": stamp(now - timedelta(hours=3)), "endTime": stamp(now)}
        body = {"metric": "PeakConcurrentPlayers", "granularity": "HalfHour", "breakdown": ["PlaceVersion"], **hours}
        # Roblox refuses a split by version that does not name the place (seen 2026-12-28)
        body["filter"] = [{"dimension": "Place", "values": [place], "operation": "In"}]
        seen = by_key(api.ask(body))
        found = sorted((int(key) for key, (_, total) in seen.items() if key.isdigit() and total > 0), reverse=True)
        return ", ".join(f"v{version}" for version in found[:8]) if found else NO_DATA

    players = None

    def player_count():
        nonlocal players
        if players is None:
            players = sum(numbers(api.ask({"metric": "DailyActiveUsers", "granularity": "OneDay", **span})))
        return players

    def per_player(metric, look, bad):
        def work():
            total = player_count()
            events = sum(numbers(api.ask({"metric": metric, "granularity": "OneDay", **span})))
            if total <= 0:
                return NO_DATA
            if total < MIN_PLAYERS:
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

    def funnel(name, word=funnel_word):
        def work():
            wanted = [{"dimension": "FunnelName", "values": [name], "operation": "In"}]
            body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"], **span}
            return word(by_key(api.ask({**body, "filter": wanted})))

        return work

    say("### Versions with players on them in the last 3 hours")
    check("Place versions", versions)
    say("### Performance")
    for label, metric, look, bad in PER_PLAYER:
        check(label, per_player(metric, look, bad))
    check("Server crashes", server_crashes)
    for label, metric, worst, look, bad in LEVELS:
        check(label, level(metric, worst, look, bad))
    say("### Funnels")
    for names in FUNNELS:
        for name in names:
            check(name + (f" (one of the {'two' if len(names) == 2 else 'three'} runs)" if len(names) > 1 else ""), funnel(name))
    check("Group joins (group_v1)", funnel("group_v1", group_word))
    return failed


def share_word(part, whole, look, bad):
    """ok, look or bad for a share, and that chance is in it while the players are few."""
    if whole < FEW:
        return NO_DATA
    return level_word(part / whole, "high", look, bad) + ("" if whole >= SOME else ", few players so partly chance")


def against(part, whole, old_part, old_whole):
    """Whether a share moved: "more than before", "fewer than before" or no clear change (two shares, z test)."""
    if whole < FEW or old_whole < FEW:
        return "too few players to compare with before"
    pooled = (part + old_part) / (whole + old_whole)
    error = (pooled * (1 - pooled) * (1 / whole + 1 / old_whole)) ** 0.5
    apart = (part / whole - old_part / old_whole) / error if error else 0
    return "more than before" if apart > SURE else "fewer than before" if apart < -SURE else "no clear change from before"


def most(counts, names=3):
    """The names that come up most, first the biggest. Never how often."""
    total = sum(counts.values())
    if total < FEW:
        return NO_DATA
    top = sorted((name for name in counts if counts[name] > 0), key=lambda name: (-counts[name], name))[:names]
    return ", then ".join(safe(name) for name in top) + ("" if total >= SOME else " (few players so partly chance)")


def read_players(api, now, since, days, say, place="", tally=None):
    """The new players since a minute, against the days before it. Returns how many lines could not be read."""
    failed = 0
    hour = timedelta(hours=1)
    # Roblox gives whole hours: the hour the change falls in belongs to neither side
    floor = since.replace(minute=0, second=0, microsecond=0)
    spans = {"since": (floor if floor == since else floor + hour, now), "before": (floor - timedelta(days=days), floor)}
    spans["all"] = (spans["before"][0], now)
    first = [f"first_{band}" for band in BANDS]
    first_minute, one_to_three = [f"first_{band}" for band in MINUTE_BANDS], ["first_1_3m"]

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
        except (KeyError, TypeError, ValueError, AttributeError):
            failed += 1
            say(f"- {label}: could not be read (an answer in a shape this script does not know)")

    kept = {}

    def ours(when, name):
        """Whether our own store holds more of an event on one side than Roblox shows: each can only miss some."""
        mine = tally.counts(*spans[when], name, "CustomField1", {}) if tally else {}
        if not mine:
            return False
        theirs = roblox(when, name, "CustomField1")
        if name == "step_time":  # of its steps we only count this one
            theirs = {"joined": theirs.get("joined", 0)}
        return sum(mine.values()) > sum(theirs.values())

    def events(when, name, by, metric="CustomEventCount", **only):
        """{the field's word: how many} of one custom event on one side, or another metric of it, from whoever has more."""
        if metric == "CustomEventCount" and ours(when, name):
            return tally.counts(*spans[when], name, by, only)
        return roblox(when, name, by, metric, **only)

    def roblox(when, name, by, metric="CustomEventCount", **only):
        """The same from Roblox. Asked once."""
        key = (when, name, by, metric, repr(sorted(only.items())))
        if key not in kept:
            wanted = [{"dimension": "CustomEventName", "values": [name], "operation": "In"}]
            wanted += [{"dimension": cut, "values": values, "operation": "In"} for cut, values in only.items()]
            start, end = spans[when]
            body = {"metric": metric, "granularity": "OneHour", "breakdown": [by], "filter": wanted}
            found = by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)}))
            kept[key] = {value: total for value, (_, total) in found.items()}
        return kept[key]

    def funnel(when, name, last=None, **only):
        """[(step number, its name, players)] of one funnel on one side, in order, up to step `last`. Asked once."""
        key = (when, name, repr(sorted(only.items())))
        if key not in kept:
            wanted = [{"dimension": "FunnelName", "values": [name], "operation": "In"}]
            wanted += [{"dimension": cut, "values": values, "operation": "In"} for cut, values in only.items()]
            start, end = spans[when]
            body = {"metric": "FunnelUserTotalCount", "granularity": "None", "breakdown": ["FunnelStep"], "filter": wanted}
            found = by_key(api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)}))
            kept[key] = [(step, *found[step]) for step in sorted(found, key=step_order)]
        return [one for one in kept[key] if last is None or (one[0].isdigit() and int(one[0]) <= last)]

    if DEEP:  # THROWAWAY: every funnel, step by step, before against after, in words
        at = lambda text: datetime.strptime("2026-12-" + text, "%Y-%m-%dT%H").replace(tzinfo=timezone.utc)
        whole, day = now.replace(minute=0, second=0, microsecond=0), timedelta(days=1)
        spans.update(
            all=(at("29T17"), whole), before3=(at("26T17"), at("29T15")),
            yellow=(at("30T04"), at("30T15")), nightbefore=(at("29T04"), at("29T15")),
            arrows=(at("29T17"), at("30T03")), eveningbefore=(at("28T17"), at("29T03")),
        )

        def size(mine, theirs):
            far = mine[0] / max(mine[1], 1) - theirs[0] / max(theirs[1], 1)
            return ("same" if abs(far) < .01 else "hair" if abs(far) < .02 else "little" if abs(far) < .05 else "clear" if abs(far) < .1 else "far") + ("" if abs(far) < .01 else "+" if far > 0 else "-")

        def pairs(when, name, only):
            rows = [one for one in funnel(when, name, **only) if one[0].isdigit()]
            return {(step, label): (max(here - there, 0), here) for (_, _, here), (step, label, there) in zip(rows, rows[1:])}

        def level(side):
            return "few players" if side[1] < FEW else "MANY" if side[0] / side[1] > .2 else "SOME" if side[0] / side[1] > .1 else "small" if side[0] / side[1] > .03 else "none"

        def told(mine, theirs):
            word = against(*mine, *theirs).split(" ")[0]
            return "few" if word == "too" else size(mine, theirs) + ("!" if word != "no" else "")

        def group(name, only, title, last=99):
            try:
                sides = {when: pairs(when, name, only) for when in ("all", "before3", "yellow", "nightbefore", "arrows", "eveningbefore")}
            except ApiError as error:
                say(f"- DEEP {title}: refused {error}")
                return
            say(f"- DEEP {title}: step: lost now | against 3 days before | yellow time against the night before | arrows evening against the evening before | yellow against arrows")
            for key in sides["all"]:
                if int(key[0]) > last:
                    continue
                get = lambda when: sides[when].get(key, (0, 0))
                say(f"  - DEEP {key[0]} {safe(key[1])}: {level(get('all'))} | {told(get('all'), get('before3'))} | {told(get('yellow'), get('nightbefore'))} | {told(get('arrows'), get('eveningbefore'))} | {told(get('yellow'), get('arrows'))}")

        part = lambda share: "none" if share == 0 else "tiny" if share < .05 else "small" if share < .15 else "part" if share < .35 else "large" if share < .65 else "most"
        def shares(title, body):
            try:
                table = {}
                for one in api.ask(body):
                    label = called(str(one["breakdowns"][0].get("value")))
                    for point in one.get("dataPoints") or []:
                        table.setdefault(str(point.get("time"))[:13], {})[label] = float(point.get("value") or 0)
                for when in sorted(table)[-14:]:
                    total = max(sum(table[when].values()), 1)
                    say(f"- DEEP AGE {title} {when}: " + ", ".join(f"{label} {part(n / total)}" for label, n in sorted(table[when].items())))
                if not table:
                    say(f"- DEEP AGE {title}: empty")
            except ApiError as error:
                say(f"- DEEP AGE {title}: refused {error}")

        hours = {"startTime": stamp(at("30T00")), "endTime": stamp(now), "breakdown": ["AgeGroupV2"]}
        shares("sessions by hour", {"metric": "TotalSessionsEndedInBucket", "granularity": "OneHour", "filter": [{"dimension": "SessionTimeBucket", "values": ["0"], "operation": "In"}], **hours})
        shares("sessions today", {"metric": "TotalSessionsEndedInBucket", "granularity": "None", "filter": [{"dimension": "SessionTimeBucket", "values": ["0"], "operation": "In"}], **hours})
        shares("players by hour", {"metric": "DailyActiveUsers", "granularity": "OneHour", **hours})
        shares("players today", {"metric": "DailyActiveUsers", "granularity": "None", **hours})
        shares("play time by hour", {"metric": "TotalPlayTimeHours", "granularity": "OneHour", **hours})
        shares("concurrent", {"metric": "ConcurrentPlayers", "granularity": "OneHour", **hours})
        for metric in ("ClientFpsP50", "ClientCrashCount", "CustomEventCount", "FunnelUserTotalCount"):
            shares(metric, {"metric": metric, "granularity": "None", **hours})
        for one in ("AgeUnder9", "Age5AndOverToUnder9", "Age9AndOverToUnder13", "Age13AndOverToUnder16", "Age16AndOverToUnder18", "Age21OrOver"):
            try:
                spans["today"] = (at("30T04"), whole)
                rows = funnel("today", "playtime_v3", AgeGroupV2=[one])
                say(f"- DEEP AGE funnel {one}: {'some' if rows and rows[0][2] >= FEW else 'few or none'}")
            except ApiError as error:
                say(f"- DEEP AGE funnel {one}: refused {error}")
        said = []
        for h in range(0, 30):
            a = at("29T12") + h * hour
            if a + hour > whole:
                break
            spans["one"], spans["ago"] = (a, a + hour), (a - day, a - day + hour)
            for when in ("one", "ago"):
                for key in [key for key in kept if key[0] == when]:
                    del kept[key]
            mine, old = [(funnel(when, "playtime_v3") or [("1", "", 0)])[0][2] for when in ("one", "ago")]
            ratio = mine / max(old, 1)
            said.append(f"{a:%d %H}Z {'much less' if ratio < .5 else 'less' if ratio < .8 else 'level' if ratio < 1.25 else 'more' if ratio < 2 else 'much more'}")
        say("- DEEP new players by hour against the day before: " + ", ".join(said))
        spans["all"], spans["yellow"], spans["nightbefore"] = (at("30T08"), whole), (at("30T08"), whole), (at("29T08"), whole - day)
        for name in ("onboarding_v4", "goals_v4", "quest_steps_v1", "playtime_v3"):
            for when in ("all", "yellow", "nightbefore"):
                for key in [key for key in kept if key[0] == when]:
                    del kept[key]
            group(name, {}, f"SINCE 3AM {name}", 78)
        return failed

    def gift_joins():
        """Whether the server has seen players in the group after the gift's Join, tile or not (GiftService)."""
        steps = {**events("before", "gift_step", "CustomField1")}
        for word, count in events("since", "gift_step", "CustomField1").items():
            steps[word] = steps.get(word, 0) + count
        joined, not_yet = steps.get("verify_joined", 0), steps.get("verify_not_yet", 0)
        if joined > 0:
            return f"{OK}: arriving"
        # a join Roblox showed late is paid and not in this line: group_v1 has it
        return f"{LOOK}: Join is tapped and none is seen at once, go by group_v1" if not_yet >= FEW else NO_DATA

    def gone(when, start, end, **only):
        """(players who never got from one step of playtime_v3 to a later one, players at the first)."""
        counts = {step: players for step, _, players in funnel(when, "playtime_v3", **only)}
        whole = counts.get(start, 0)
        return max(whole - counts.get(end, 0), 0), whole

    def played(start, end, levels):
        def work():
            word = share_word(*gone("since", start, end), *levels)
            return word if word == NO_DATA else f"{word}; {against(*gone('since', start, end), *gone('before', start, end))}"

        return work

    def moved_since(end):
        """Whether more new saves stop before a mark of playtime_v3 than before (issue 4765). No good or bad: we have no line."""
        return lambda: against(*gone("since", JOINED, end), *gone("before", JOINED, end))

    def after_recap():
        """Whether more new players get past the first recap than before: to the first quest's pay, and to the first hire."""

        def lost(when, end):
            counts = {step: players for step, _, players in funnel(when, "onboarding_v4")}
            whole = counts.get(RECAP_STEP, 0)
            return max(whole - counts.get(end, 0), 0), whole

        if lost("since", HIRED_STEP)[1] < FEW:
            return NO_DATA
        told = [
            f"lost before {name}, {against(*lost('since', end), *lost('before', end))}"
            for end, name in ((PAID_STEP, "first_quest_paid"), (HIRED_STEP, "helper_hired"))
        ]
        return "; ".join(told)

    def hired_jo():
        """(issue 4723) Whether enough new players do the Hire Jo quest. goals_v4 only: servers too old for the
        lit Helpers button do not send it."""
        counts = {name: players for _, name, players in funnel("since", "goals_v4")}
        whole = counts.get("wash_first_cats", 0)
        if whole < HIRE_JO_PLAYERS:
            return NO_DATA
        return share_word(max(whole - counts.get("hire_jo", 0), 0), whole, *HIRE_JO)

    def devices(end):
        def work():
            sides = {kind: gone("since", JOINED, end, CustomField1=[kind]) for kind in DEVICES}
            part, whole = (sum(side[at] for side in sides.values()) for at in (0, 1))
            if whole < FEW:
                return NO_DATA
            worse = [
                kind
                for kind, (lost, count) in sides.items()
                if against(lost, count, part - lost, whole - count) == "more than before"
            ]
            return f"{LOOK}: more on {', '.join(worse)}" if worse else f"{OK}: no kind of device stands out"

        return work

    def before_box():
        """(issue 4723) Who the players are that stop before the first box opens. The device comes with the game's own
        loaded report (FunnelController), so "unknown" is a player who left before that, or whose device needed over 15 s."""
        lost, seen, at = {}, {}, {}
        for kind in (*DEVICES, "unknown"):
            counts = {name: players for _, name, players in funnel("since", "onboarding_v4", CustomField1=[kind])}
            seen[kind] = counts.get("joined", 0)
            lost[kind] = max(seen[kind] - counts.get("box_opened", 0), 0)
            for one, two in zip(OPENING[:4], OPENING[1:5]):
                at.setdefault(kind, {})[two] = max(counts.get(one, 0) - counts.get(two, 0), 0)
        part = sum(lost.values())
        if part < FEW:
            return NO_DATA

        def band(share):
            return "hardly any" if share < 0.05 else "some" if share < 0.25 else "many" if share < 0.5 else "most"

        told = [f"of those who stop, {band(lost['unknown'] / part)} had not finished loading"]
        for kind, count in seen.items():
            if count >= FEW:
                word = band(lost[kind] / count)
                few = "" if count >= SOME else " (few players)"
                told.append(f"{kind}: {word} stop, most before {most(at[kind], 2)}{few}")
        return "; ".join(told)

    def ad_words(start, end):
        """(issue 4660) Whether an ad's players leave faster than those no ad word came with, and how those did against before."""

        def work():
            sides = {word: gone("since", start, end, CustomField2=[word]) for word in (*AD_WORDS, "none")}
            lost, whole = sides.pop("none")
            if whole + sum(count for _, count in sides.values()) < FEW:
                return NO_DATA
            told = [
                f"{word}: {'more' if said == 'more than before' else 'fewer' if said == 'fewer than before' else 'about as many'}"
                for word, (part, count) in sides.items()
                if min(count, whole) >= FEW and (said := against(part, count, lost, whole))
            ]
            ads_say = "against players with no ad word, " + ", ".join(told) if told else "too few with an ad word to compare"
            if whole < FEW:
                return f"{ads_say}; too few with no ad word"
            return f"{ads_say}; with no ad word, {against(lost, whole, *gone('before', start, end))}"

        return work

    def path(name, last=None, first=None, **only):
        """The steps of a funnel that lose more players than ONE_STEP allows, by the step they never reached."""

        def work():
            steps = funnel("since", name, **only)
            if last:
                steps = [one for one in steps if one[0].isdigit() and int(one[0]) <= last]
            if first:
                steps = [one for one in steps if one[0].isdigit() and int(one[0]) >= first]
            if not steps or steps[0][2] < FEW:
                return NO_DATA
            found = {LOOK: [], BAD: []}
            for (_, _, here), (_, label, there) in zip(steps, steps[1:]):
                word = level_word(1 - there / here, "high", *ONE_STEP) if here >= FEW else OK
                if word != OK:
                    found[word].append(safe(label) + ("" if here >= SOME else " (few players)"))
            told = [f"{word}: lost before {', '.join(names)}" for word in (BAD, LOOK) if (names := found[word])]
            if told:
                return "; ".join(told)
            lost = {label: before[2] - players for before, (_, label, players) in zip(steps, steps[1:])}
            lost = {label: count for label, count in lost.items() if count > 0}
            names = ", ".join(safe(label) for label in sorted(lost, key=lambda label: -lost[label])[:3])
            return f"{OK}: no step loses many" + (f", the most before {names}" if names else "")

        return work

    def lost_most(name, first=1, names=8):
        """The steps of a funnel that lose the most players, most first: the biggest gap by players, not by share."""

        def work():
            steps = [one for one in funnel("since", name) if one[0].isdigit() and int(one[0]) >= first]
            if not steps or steps[0][2] < FEW:
                return NO_DATA
            lost = {label: here - there for (_, _, here), (_, label, there) in zip(steps, steps[1:]) if here > there}
            chance = "" if steps[0][2] >= SOME else " (few players so partly chance)"
            top = sorted(lost, key=lambda label: (-lost[label], label))[:names]
            whole = sum(lost.values())
            half, so_far = [], 0  # the fewest steps that hold half of everyone lost
            for label in top:
                half.append(label)
                so_far += lost[label]
                if so_far >= whole / 2:
                    break
            told = ", then ".join(map(safe, top)) or "none"
            return f"{told}{chance}" + (f"; half of all lost before {', '.join(map(safe, half))}" if so_far >= whole / 2 > 0 else "")

        return work

    def washed_at(step):
        """How many customers' cats those who stopped at a step had washed by hand (quit_point's third field)."""
        return lambda: most(events("since", "quit_point", "CustomField3", CustomField1=[step]), 6)

    def at_step(name, label, **only):
        return {shown: players for _, shown, players in funnel("since", name, **only)}.get(label, 0)

    def washes(label):
        """First session washes at a step, on wash_v3 and on wash_v4 (its place while sprayFirst is on, live 119 and later)."""
        return sum(at_step(name, label, CustomField1=["first_session"]) for name in WASHES)

    def quests_at(label):
        """Players at a main quest, on each goals funnel: a player is in one of them."""
        return sum(at_step(name, label) for name in GOALS)

    # Two funnels side by side. onboarding_v3 fills in the first customer's steps for a player with an early gift or pet
    # (issue 4359, builds up to live 118), so how many really washed comes from the wash funnels and the quests.
    milestones = {
        "spa": lambda: sum(at_step(name, "spa_opened") for name in ONBOARDINGS),
        "card": lambda: quests_at("first_goal_shown"),
        "picked": lambda: washes("picked"),
        "paid": lambda: washes("paid"),
        "coins": lambda: sum(at_step(name, "first_coins") for name in ONBOARDINGS),
        "three_minutes": lambda: at_step("playtime_v3", "played_3m"),
        "five_minutes": lambda: at_step("playtime_v3", "played_5m"),
        "two": lambda: quests_at("wash_first_cats"),
    }

    def pace(mark):
        """The furthest main quest that at least half as many players did as played to `mark`, and the first most did not."""

        def work():
            whole = at_step("playtime_v3", mark)
            if whole < FEW:
                return NO_DATA
            labels = dict.fromkeys(label for name in GOALS for _, label, _ in funnel("since", name))
            # the ten of goals_v4 come in an order of their own, so the furthest is the one the fewest players did
            quests = sorted(((label, quests_at(label)) for label in labels), key=lambda quest: -quest[1])
            half = [label for label, players in quests if players >= whole / 2]
            nearly = [label for label, players in quests if players >= whole * 0.8]
            chance = "" if whole >= SOME else ", few players so partly chance"
            if not half:
                return f"half have not done any{chance}"
            most_have = f", most have {safe(nearly[-1])}" if nearly and nearly[-1] != half[-1] else ""
            return f"half have {safe(half[-1])}{most_have}{chance}"

        return work

    def between(start, end, levels):
        def work():
            whole, there = milestones[start](), milestones[end]()
            return share_word(max(whole - there, 0), whole, *levels)

        return work

    # The player's own choice: a server that closes ends sessions too.
    chosen = ["loading", "opening", "carrying", "washing", "window", "idle"]

    def ends(when, bands):
        counts = events(when, "session_end", "CustomField3", CustomField1=chosen)
        return sum(counts.get(band, 0) for band in bands)

    def newest():
        start, end = spans["since"]
        wanted = [{"dimension": "CustomEventName", "values": ["session_end"], "operation": "In"}]
        body = {"metric": "CustomEventCount", "granularity": "OneHour", "filter": wanted}
        series = api.ask({**body, "startTime": stamp(start), "endTime": stamp(end)})
        times = [point["time"][:13] for one in series for point in one.get("dataPoints") or [] if point.get("value")]
        if not times:
            return "no session that ended after it has arrived yet"
        last = datetime.strptime(max(times), "%Y-%m-%dT%H").replace(tzinfo=timezone.utc)
        return "arriving, " + ("up to the last few hours" if now - last <= 4 * hour else "but hours behind")

    def own_counts():
        """Whether our own store fills, and which events are read from it."""
        if not tally.hours:
            return f"{NO_DATA}, the switch eventTally is off or no server has written yet"
        last = "up to the last few hours" if now - max(tally.hours) <= 4 * hour else "but hours behind"
        used = [name for name in TALLIED if ours("since", name)]
        return f"arriving, {last}; read from it: {', '.join(used) or 'none, Roblox has as many'}"

    def come_back():
        """The daily come back message (switch comeBackReal, issue 5299): only our own store has it."""
        def said(by, **only):
            return tally.counts(*spans["since"], "come_back", by, only)

        became, joined = said("CustomField1"), said("CustomField2", CustomField1=["joined"])
        sent = said("CustomField2", CustomField1=["sent"])
        if joined.get("differs"):
            return f"{BAD}: a join paid something else than the message said, turn comeBackReal off"
        if not sent:
            if became.get("retry") or became.get("refused"):
                return f"{BAD}: none went out, Roblox took none"
            return f"{NO_DATA}, the first is due a day after a player leaves"
        kinds = " and ".join(word for key, word in (("comeBack", "coins"), ("gift_ready", "gift")) if sent.get(key))
        taps = events("since", "notify_join", "CustomField1")
        parts = [f"{LOOK if became.get('retry', 0) > sum(sent.values()) else OK}: going out ({kinds})"]
        parts.append("refused for some players" if became.get("refused") else "none refused")
        parts.append("joins pay what it said" if joined.get("as_said") else "nobody it was sent to is back yet")
        parts.append("tapped" if taps.get("comeBack") or taps.get("gift_ready") else "no tap seen yet")
        return "; ".join(parts)

    def joins():
        rates = {}
        for when, (start, end) in spans.items():
            if ours(when, "step_time"):  # a side that began before we counted
                start = max(start, min(tally.hours))
            rates[when] = events(when, "step_time", "CustomField1").get("joined", 0) / max((end - start) / hour, 1)
        new, old = rates["since"], rates["before"]
        if new <= 0:
            return NO_DATA
        return "more an hour than before" if new > 1.25 * old else "fewer an hour than before" if new < 0.8 * old else (
            "about as many an hour as before"
        )

    def ended_in(bands, levels):
        def work():
            part, whole = ends("since", bands), ends("since", first)
            word = share_word(part, whole, *levels)
            return word if word == NO_DATA else f"{word}; {against(part, whole, ends('before', bands), ends('before', first))}"

        return work

    def loading():
        sides = [events(when, "session_end", "CustomField1") for when in ("since", "before")]
        (part, whole), (old, old_whole) = [
            (side.get("loading", 0), sum(side.get(name, 0) for name in chosen)) for side in sides
        ]
        word = share_word(part, whole, *LOADING)
        return word if word == NO_DATA else f"{word}; {against(part, whole, old, old_whole)}"

    def stopped(steps):
        def work():
            now_, old = (events(when, "quit_point", "CustomField1") for when in ("since", "before"))
            part = {name: count for name, count in now_.items() if name in steps}
            if sum(now_.values()) < FEW:
                return NO_DATA
            told = against(
                sum(part.values()),
                sum(now_.values()),
                sum(count for name, count in old.items() if name in steps),
                sum(old.values()),
            )
            return f"{told}; most often at {most(part)}" if sum(part.values()) >= FEW else f"{told}; hardly any"

        return work

    def left_at(bands, names=5):
        """(issue 5114) The step new players stood at as they left in these minutes, most first, with what they did there."""
        only = {"CustomField2": bands, "CustomField3": chosen}
        counts = events("since", "quit_when", "CustomField1", **only)
        if sum(counts.values()) < FEW:
            return NO_DATA
        told = []
        for step in sorted((name for name in counts if counts[name] > 0), key=lambda name: (-counts[name], name))[:names]:
            doing = events("since", "quit_when", "CustomField3", **{**only, "CustomField1": [step]})
            did = max(sorted(doing), key=doing.get, default="")
            told.append(f"{safe(step)} ({safe(did)})")
        return ", then ".join(told) + ("" if sum(counts.values()) >= SOME else " (few players so partly chance)")

    def phones(bands):
        """Whether these bands lose more players on one kind of device than on the others."""
        everyone = events("since", "session_end", "Platform", CustomField1=chosen, CustomField3=first)
        early = events("since", "session_end", "Platform", CustomField1=chosen, CustomField3=bands)
        total, gone = sum(everyone.values()), sum(early.values())
        if total < FEW:
            return NO_DATA
        worse = [
            kind
            for kind, count in everyone.items()
            if against(early.get(kind, 0), count, gone - early.get(kind, 0), total - count) == "more than before"
        ]
        names = [kind.lower() for kind in worse if kind.isalpha()]
        return f"{LOOK}: more on {', '.join(sorted(names))}" if worse else f"{OK}: no kind of device stands out"

    def first_ten():
        """(issue 4827) New players gone in their first 10 seconds: how many, on which device, doing what. One who left
        before the save loaded is never in first_ (the game cannot know yet if they are new), so those are told apart."""
        ten = f"first_{FIRST_TEN}"
        part, whole = ends("since", [ten]), ends("since", first)
        loading_ = events("since", "session_end", "CustomField3", CustomField1=["loading"]).get(f"later_{FIRST_TEN}", 0)
        if part + loading_ <= 0:
            return f"{NO_DATA}, or no build that counts them yet"
        word = share_word(part, whole, *TEN_SECONDS)
        if word == NO_DATA:
            return word
        old_word = f"first_{OLD_MINUTE}"
        if ends("since", [old_word]) > 0:
            word += "; reads too low, older servers do not count them"
        elif ends("before", [ten]) > 0 and ends("before", [old_word]) <= 0:
            word += f"; {against(part, whole, ends('before', [ten]), ends('before', first))}"
        else:
            word += "; not counted before"
        doing = events("since", "session_end", "CustomField1", CustomField3=[ten])
        doing = most({name: count for name, count in doing.items() if name in chosen})
        told = f"{word}; by device {phones([ten])}; doing as they left: {doing}"
        if part + loading_ < FEW:
            return told
        share = loading_ / (part + loading_)
        many = "more players than these" if share > 0.5 else "hardly any" if share < 0.1 else "fewer players than these"
        return f"{told}; gone that soon with the save still loading, new or not: {many}"

    def builds(session):
        """Whether players leave faster while a build runs than with nothing building, and on which build."""
        only = {"CustomField3": [f"{session}_{left}" for left in (*TIME_LEFT, "done", "none")]}
        left = events("since", "build_wait", "CustomField1", CustomField2=["left"], **only)
        spent = events("since", "build_wait", "CustomField1", "CustomEventSumValue", **only)
        idle, idle_time = left.get("none", 0), spent.get("none", 0)
        left = {name: count for name, count in left.items() if name != "none" and count > 0}
        if sum(left.values()) < FEW:
            return NO_DATA
        most_left = f"most often on {most(left)}"
        if idle < FEW:
            return f"{most_left}; too few left with nothing building to compare with"

        def faster(names):  # players who left for each second spent, against the seconds with nothing building
            lost, time_ = (sum(side.get(name, 0) for name in names) for side in (left, spent))
            return lost >= FEW and against(lost, time_, idle, idle_time) == "more than before"

        worse = sorted((name for name in left if faster([name])), key=lambda name: -left[name])
        if worse:
            return f"{LOOK}: faster than with nothing building on {', '.join(map(safe, worse))}; {most_left}"
        if faster(left):
            return f"{LOOK}: faster than with nothing building, no one build stands out; {most_left}"
        return f"{OK}: no faster than with nothing building; {most_left}"

    def far_from_spa():
        """(issue 4763) Players who left the game while far from their spa, where the Teleport Spa button showed."""
        chosen_ = {"CustomField1": ["own_spa", "hotel", "by_own_spa", "other_spa", "town"]}
        sides = [events(when, "leave_where", "CustomField2", **chosen_) for when in ("since", "before")]
        (part, whole), (old, old_whole) = [
            (side.get("far_under_1m", 0) + side.get("far_over_1m", 0), sum(side.values())) for side in sides
        ]
        if whole < FEW:
            return NO_DATA
        few, many = FAR_AWAY
        level = "hardly any" if part / whole < few else "many" if part / whole > many else "some"
        chance = "" if whole >= SOME else ", few players so partly chance"
        return f"{level}{chance}; {against(part, whole, old, old_whole)}"

    # Whole days, for what Roblox gives by day: the day of the change is after it when it came in its first three hours,
    # before it in its last three, and otherwise on neither side.
    midnight = floor.replace(hour=0)
    day = timedelta(days=1)
    after = midnight if since.hour < 3 else midnight + day
    until = midnight if since.hour < 21 else midnight + day
    whole_days = {"since": (after, now), "before": (until - timedelta(days=days), until)}

    def daily(when, metric, by=None, **only):
        """{the breakdown's value: the numbers of its days} of one of Roblox's own metrics on one side. Asked once."""
        key = (when, metric, by, repr(sorted(only.items())))
        if key not in kept:
            start, end = whole_days[when]
            if start >= end:
                return {}
            body = {"metric": metric, "granularity": "OneDay", "startTime": stamp(start), "endTime": stamp(end)}
            if by:
                body["breakdown"] = [by]
            if only:
                body["filter"] = [{"dimension": cut, "values": values, "operation": "In"} for cut, values in only.items()]
            found = {}
            for one in api.ask(body):
                name = str(one["breakdowns"][0].get("value")) if by else ""
                found.setdefault(name, []).extend(numbers([one]))
            kept[key] = found
        return kept[key]

    def nights():
        """(issue 5300) {side: {the words of a first day: [new players, those of them who came back the next day]}}, from
        return_who (src/shared/ReturnWhoRules.luau). A first day counts once its next day is over, so a player who joined
        today is not one who stayed away; before the change it counts when that next day was over by then too."""
        read_from = spans["before"][0]
        begin = {"since": after, "before": read_from.replace(hour=0) + day * bool(read_from.hour)}
        end = {"since": now - hour, "before": until}  # an hour for the servers to write their last counts
        sides = {"since": {}, "before": {}}
        for at, rows in tally.hours.items() if tally else ():
            for (name, what, words, late, _), count in rows:
                if name != "return_who":
                    continue
                joined = at.replace(hour=0) - day * ((what == "next_day") + (late == "after_midnight"))
                for when, side in sides.items():
                    if begin[when] <= joined and joined + 2 * day <= end[when]:
                        side.setdefault(words, [0, 0])[what == "next_day"] += -count if what == "taken_back" else count
        return sides

    def came_back(word=None):
        """Whether more new players came back the next day than before; with `word`, those whose first day has it, and
        against the others."""

        def work():
            def total(side, with_word=True):
                found = [pair for words, pair in side.items() if word is None or (word in words.split("-")) == with_word]
                return sum(back for _, back in found), sum(new for new, _ in found)

            sides = nights()
            part, whole = total(sides["since"])
            if whole < FEW:
                return f"{NO_DATA}, a first day counts once its next day is over"
            old, old_whole = total(sides["before"])
            told = against(part, whole, old, old_whole) if old_whole else "not counted before"
            if word is None:
                return told
            others = {"more than before": "more", "fewer than before": "fewer", "no clear change from before": "about as many"}
            said = others.get(against(part, whole, *total(sides["since"], False)))
            return f"{said + (' as of the others' if said.startswith('about') else ' than of the others') if said else 'too few others to compare'}; {told}"

        return work

    def lost_by(when, second, by=None):
        """({the breakdown's value: new players gone before `second` of their first session}, {it: all of them})."""
        there = {}
        for at in (START, second):
            found = daily(when, "TotalSessionsEndedInBucket", by, SessionTimeBucket=[at])
            there[at] = {name: sum(values) for name, values in found.items()}
        return {name: max(count - there[second].get(name, 0), 0) for name, count in there[START].items()}, there[START]

    def bounced(second):
        def work():
            (part, whole), (old, old_whole) = [
                [sum(side.values()) for side in lost_by(when, second)] for when in ("since", "before")
            ]
            word = share_word(part, whole, *FIRST_MINUTE)
            return word if word == NO_DATA else f"{word}; {against(part, whole, old, old_whole)}"

        return work

    def standing_out(early, everyone):
        """The names that lose more than all the others together do, the most players first."""
        gone, total = sum(early.values()), sum(everyone.values())
        if total < FEW:
            return NO_DATA
        worse = [
            name
            for name, count in sorted(everyone.items(), key=lambda pair: -pair[1])
            if against(early.get(name, 0), count, gone - early.get(name, 0), total - count) == "more than before"
        ]
        if not worse:
            return f"{OK}: none stands out" + ("" if total >= SOME else ", few players so partly chance")
        return f"{LOOK}: more on " + ", ".join(
            called(name) + ("" if everyone[name] >= SOME else " (few players)") for name in worse
        )

    def bounced_by(second, by):
        def work():
            """Who loses more now, and who did in the days before too: an update cannot be the cause of those."""
            (lost, everyone), (old_lost, old_everyone) = lost_by("since", second, by), lost_by("before", second, by)
            now_, old = standing_out(lost, everyone), standing_out(old_lost, old_everyone)
            if not now_.startswith(LOOK):
                return now_
            moved = [
                f"{called(name)} {against(lost[name], everyone[name], old_lost.get(name, 0), old_everyone.get(name, 0))}"
                for name in sorted(everyone, key=lambda name: -everyone[name])
                if f"{called(name)}," in f"{now_},".replace(" (few players)", "")
            ]
            return f"{now_}; before: {old.removeprefix(f'{LOOK}: ').removeprefix(f'{OK}: ')}; {', '.join(moved)}"

        return work

    def step_lost(start, end, levels):
        """A stretch of playtime_v3 and the devices it loses more on."""

        def work():
            lost, whole = gone("since", start, end)
            word = share_word(lost, whole, *levels)
            if word == NO_DATA:
                return word
            systems = lost_by("since", HALF_MINUTE, "OperatingSystem")[1]
            told = []
            for words, cut, kinds in (("device", "CustomField1", DEVICES), ("system", "OperatingSystem", systems)):
                sides = {kind: gone("since", start, end, **{cut: [kind]}) for kind in kinds}
                early = {kind: part for kind, (part, _) in sides.items()}
                told.append(f"by {words} {standing_out(early, {kind: count for kind, (_, count) in sides.items()})}")
            return f"{word}; {against(lost, whole, *gone('before', start, end))}; {'; '.join(told)}"

        return work

    def never_in(only_on=None):
        """(new players who never got to the funnel's first step, their save loaded; all of Roblox's new players) on the
        whole days both have. Roblox counts a new player, the funnel a new save: nearly but not quite the same people."""
        cut = {"OperatingSystem": [only_on]} if only_on else {}
        start, end = whole_days["since"]
        if start >= end:  # no whole day since then yet: Roblox refuses the question (seen 2026-12-28)
            return 0, 0
        body = {"metric": "TotalSessionsEndedInBucket", "granularity": "OneDay", "startTime": stamp(start), "endTime": stamp(end)}
        wanted = {"SessionTimeBucket": [START], **cut}
        body["filter"] = [{"dimension": one, "values": values, "operation": "In"} for one, values in wanted.items()]
        points = [point for one in api.ask(body) for point in one.get("dataPoints") or [] if point.get("value")]
        if not points:
            return 0, 0
        last = datetime.strptime(max(point["time"] for point in points)[:10], "%Y-%m-%d").replace(tzinfo=timezone.utc)
        spans["whole"] = (start, min(last + day, now))
        came = sum(point["value"] for point in points)
        loaded = sum(players for name in ONBOARDINGS for step, _, players in funnel("whole", name, **cut) if step == JOINED)
        return came - loaded, came

    def not_in():
        lost, whole = never_in()
        if whole < FEW:
            return NO_DATA
        if lost < 0:
            return f"{OK}: none, more new saves than new players"
        sides = {name: never_in(name) for name in lost_by("since", HALF_MINUTE, "OperatingSystem")[1]}
        early = {name: max(part, 0) for name, (part, _) in sides.items()}
        worse = standing_out(early, {name: count for name, (_, count) in sides.items()})
        return f"{share_word(lost, whole, *LOADING)}; by system {worse}"

    def steps_by_system(name, last):
        """The steps of a funnel that one system loses more players at than the others, system by system."""

        def work():
            found, everyone = {}, 0
            for system in lost_by("since", HALF_MINUTE, "OperatingSystem")[1]:
                steps = funnel("since", name, last=last, OperatingSystem=[system])
                everyone += steps[0][2] if steps else 0
                for (_, _, here), (step, shown, there) in zip(steps, steps[1:]):
                    found.setdefault((step_order(step), shown), {})[system] = (max(here - there, 0), here)
            if everyone < FEW:
                return NO_DATA
            told = []
            for (_, shown), sides in sorted(found.items()):
                worse = standing_out({one: part for one, (part, _) in sides.items()}, {one: n for one, (_, n) in sides.items()})
                if worse.startswith(LOOK):
                    told.append(f"{safe(shown)} {worse.removeprefix(f'{LOOK}: ')}")
            return f"{LOOK}: " + "; ".join(told) if told else f"{OK}: no step stands out on one system"

        return work

    def level_by(metric, by, worst, look, bad):
        """A word for each kind, the middle of its days: ok, look or bad past the same edges as the plain health read."""

        def work():
            words = {OK: [], LOOK: [], BAD: []}
            for name, values in daily("since", metric, by).items():
                if values:
                    value = middle(values)
                    value = 100 * value if "Percentage" in metric and max(values) <= 1 else value
                    words[level_word(value, worst, look, bad)].append(called(name))
            told = [f"{word}: {', '.join(sorted(names))}" for word in (BAD, LOOK, OK) if (names := words[word])]
            return "; ".join(told) if told else NO_DATA

        return work

    def crashes(metric, by, when="since"):
        """Which kinds have more of these than their share of the players online says, hour by hour. Without `place` Roblox
        refuses a split by version."""

        def work():
            start, end = spans[when]
            body = {"granularity": "OneHour", "breakdown": [by], "startTime": stamp(start), "endTime": stamp(end)}
            if by == "PlaceVersion":
                body["filter"] = [{"dimension": "Place", "values": [place], "operation": "In"}]
            count = {name: total for name, (_, total) in by_key(api.ask({**body, "metric": metric})).items()}
            online = {name: total for name, (_, total) in by_key(api.ask({**body, "metric": "PeakConcurrentPlayers"})).items()}
            total, whole = sum(count.values()), sum(online.values())
            if total <= 0:
                return f"{OK}: none"
            if total < FEW or whole <= 0:
                return "a few, too few to split"
            more = []
            for name in sorted(online, key=lambda name: -online[name]):
                usual = total * online[name] / whole  # how many it would have if all were alike
                if usual > 0 and count.get(name, 0) - usual > SURE * max(usual, 1) ** 0.5:
                    more.append((f"v{name}" if by == "PlaceVersion" and name.isdigit() else called(name)))
            return f"{LOOK}: more on {', '.join(more)}" if more else f"{OK}: none stands out"

        return work

    def short_visits(by):
        """The countries, languages or sources with enough new players whose average visit is short against everyone's."""

        def work():
            everyone = daily("since", "AverageSessionLengthMinutes", **NEW).get("", [])
            players = {name: sum(values) for name, values in daily("since", "DailyActiveUsers", by, **NEW).items()}
            total = sum(players.values())
            if not everyone or total < FEW:
                return NO_DATA
            usual = middle(everyone)
            each = daily("since", "AverageSessionLengthMinutes", by, **NEW)
            enough = [name for name in sorted(players, key=lambda name: -players[name]) if players[name] >= FEW][:12]
            short = [name for name in enough if each.get(name) and middle(each[name]) < SHORT_VISITS * usual]
            most_from = f"most players: {', '.join(called(name) for name in enough[:4])}" if enough else "too few from any one"
            if not short:
                return f"{OK}: none is short; {most_from}"
            names = ", ".join(called(name) + ("" if players[name] >= SOME else " (few players)") for name in short)
            return f"{LOOK}: short for {names}; {most_from}"

        return work

    def arrived():
        """The newest day each custom event has, so a stop on Roblox's side or ours is seen."""
        told = []
        for name in ARRIVING:
            wanted = [{"dimension": "CustomEventName", "values": [name], "operation": "In"}]
            body = {"metric": "CustomEventCount", "granularity": "OneDay", "filter": wanted}
            series = api.ask({**body, "startTime": stamp(now - 14 * day), "endTime": stamp(now)})
            times = [point["time"][:10] for one in series for point in one.get("dataPoints") or [] if point.get("value")]
            told.append(f"{name} {ago(max(times), now) if times else 'never in two weeks'}")
        return ", ".join(told)

    def shop_most(name, by, names=5, **only):
        """What comes up most in one of the Shop's events, first the most. Never how often."""

        def work():
            counts = {word: count for word, count in events("since", name, by, **only).items() if count > 0}
            total = sum(counts.values())
            if total < FEW:
                return NO_DATA
            top = sorted(counts, key=lambda word: (-counts[word], word))[:names]
            chance = "" if total >= SOME else " (few taps so partly chance)" if name == "shop_tap" else " (few visits so partly chance)"
            return ", then ".join(map(called, top)) + chance

        return work

    def shop_no_tap():
        counts = events("since", "shop_visit", "CustomField2")
        total = sum(counts.values())
        if total < FEW:
            return NO_DATA
        share = counts.get("none", 0) / total
        word = "nearly all visits" if share > 0.9 else "most visits" if share > 0.5 else "less than half of the visits"
        return word + ("" if total >= SOME else ", few visits so partly chance")

    def server_crashes():
        start, end = (stamp(when) for when in spans["since"])
        body = {"metric": "ServerCrashCount", "granularity": "OneHour", "startTime": start, "endTime": end}
        return level_word(sum(numbers(api.ask(body))), "high", 0, 2)

    def saves():
        start, end = (stamp(when) for when in spans["since"])
        body = {"metric": "DataStoreRequestsByStatus", "granularity": "OneHour", "breakdown": ["DataStoreStatus"]}
        counts = by_key(api.ask({**body, "startTime": start, "endTime": end}))
        total = sum(count for _, count in counts.values())
        good = sum(count for value, (said, count) in counts.items() if re.search(r"\b(ok|success\w*|200)\b", f"{value} {said}", re.I))
        if total <= 0:
            return NO_DATA
        return level_word(1 - good / total, "high", *SAVE_ERRORS) if good else "in words this script does not know"

    def ads():
        start, end = (stamp(when) for when in spans["since"])
        body = {"metric": "SponsoredAdsImpressions", "granularity": "OneHour", "startTime": start, "endTime": end}
        return "being shown" if sum(numbers(api.ask(body))) > 0 else NO_DATA

    say("### What has arrived")
    check("Sessions since then", newest)
    check("New players", joins)
    check("Newest day of the custom events", arrived)
    if tally:
        check("Our own counts of the custom events", own_counts)
        check("The daily come back message (comeBackReal)", come_back)
    check("Ads (not how well they do)", ads)
    say("### Errors since then")
    check("Server crashes", server_crashes)
    check("The save store's answers", saves)
    say("### Who leaves first (Roblox's own numbers, whole days, about a day behind)")
    check("New players gone in the first half minute", bounced(HALF_MINUTE))
    check("New players gone in the first minute", bounced(MINUTE))
    for words, by in SPLITS:
        check(f"Gone in the first half minute by {words}", bounced_by(HALF_MINUTE, by))
        check(f"Gone in the first minute by {words}", bounced_by(MINUTE, by))
    check("Never got as far as a loaded save", not_in)
    check("Short visits by country", short_visits("Country"))
    check("Short visits by language", short_visits("Locale"))
    check("Short visits by where they came from", short_visits("FirstPlayAcquisitionSource"))
    say("### Crashes, against the players online")
    for words, metric in (("Crashes on devices", "ClientCrashCount"), ("Out of memory", "OomUnexpectedExits")):
        check(f"{words} by system", crashes(metric, "OperatingSystem"))
        check(f"{words} by kind of device", crashes(metric, "Platform"))
        check(f"{words} by version, the days before too", crashes(metric, "PlaceVersion", "all"))
    for words, metric, worst, look, bad in LEVELS[:3]:
        check(f"{words}, by system", level_by(metric, "OperatingSystem", worst, look, bad))
        check(f"{words}, by kind of device", level_by(metric, "Platform", worst, look, bad))
    say("### How far new players get (funnels, the same day)")
    check("In the game but never moved", step_lost(JOINED, MOVED, LOADING))
    check("Moved but gone within half a minute of play", step_lost(MOVED, HALF_MINUTE_STEP, ONE_STEP))
    check("Who stops before the first box opens", before_box)
    check("Steps of the opening that lose more on one system", steps_by_system("onboarding_v4", 25))
    check("Minutes that lose more on one system", steps_by_system("playtime_v3", 10))
    check("Gone within a minute of play", played(JOINED, ONE_MINUTE, FIRST_MINUTE))
    check("Gone in minutes one to three", played(ONE_MINUTE, THREE_MINUTES, FIRST_THREE))
    check("Gone before five minutes of play", moved_since(FIVE_MINUTES))
    check("Gone before ten minutes of play", moved_since(TEN_MINUTES))
    check("First minute by device", devices(ONE_MINUTE))
    check("First three minutes by device", devices(THREE_MINUTES))
    check("First minute by ad word", ad_words(JOINED, ONE_MINUTE))
    check("Minutes one to three by ad word", ad_words(ONE_MINUTE, THREE_MINUTES))
    check("Play time, mark by mark", path("playtime_v3", last=10))
    check("Steps that lose the most players (onboarding_v4)", lost_most("onboarding_v4"))
    check("Marks of play time that lose the most players", lost_most("playtime_v3"))
    check("Main quests that lose the most players (goals_v4)", lost_most("goals_v4"))
    # visit_v1 to its tenth minute (step 11): the marks after it are long stretches that lose many on a good day too.
    for session, label in (("first_session", "First visits"), ("later_session", "Later visits")):
        check(f"{label}, minute by minute (visit_v1)", path("visit_v1", last=11, CustomField2=[session]))
    for name in ONBOARDINGS:
        check(f"Opening and first customer in {name}, step by step", path(name, last=25))
    # From first_recap_closed (25) to the second cat's recap (39), where half of the new players were lost.
    check("First recap to the second cat (onboarding_v4)", path("onboarding_v4", first=25, last=39))
    check("After the first recap, against before (onboarding_v4)", after_recap)
    check("Hire Jo after the first wash, against its pass mark (goals_v4)", hired_jo)
    check("Spa open but no goal card", between("spa", "card", ONE_STEP))
    check("Spa open but no customer's cat picked up", between("spa", "picked", ONE_STEP))
    check("Picked up a cat but never paid for a wash", between("picked", "paid", ONE_STEP))
    # The first quest is done with the first customer's wash (switch firstTwo) and counts once it is paid: by its Claim
    # (questTapClaim), or by itself when its card is in plain view (mainQuestPays), so there is no Claim to miss then.
    # wash_v4 holds more players than onboarding and the quests do (read on live 2026-12-28; why is not known). So a drop
    # from paid to first_coins is who is counted, and only one from first_coins to the quest is a quest not counted.
    check("One wash paid but not in the onboarding funnel", between("paid", "coins", ONE_STEP))
    check("One wash paid but first quest not counted", between("coins", "two", ONE_STEP))
    check("Played three minutes, first quest not counted", between("three_minutes", "two", ONE_STEP))
    check("Played five minutes, first quest not counted", between("five_minutes", "two", ONE_STEP))
    for name in WASHES:
        check(f"Washes in the first session, step by step ({name})", path(name, CustomField1=["first_session"]))
    for name in GOALS:
        check(f"Main quests, one by one ({name})", path(name))
    check("Steps inside the ten quests that lose the most players (quest_steps_v1)", lost_most("quest_steps_v1"))
    check("Steps inside the ten quests, one by one (quest_steps_v1)", path("quest_steps_v1"))
    say("### How far the main quests are by time played")
    for mark in PACE:
        check(mark, pace(mark))
    say("### The other funnels")
    check("Play time after ten minutes", path("playtime_v3", first=9))
    for name in WASHES:
        check(f"Washes in later sessions, step by step ({name})", path(name, CustomField1=["later_session"]))
    for name in SHOPS:
        check(f"Shop visits ({name})", path(name))
    check("Starter Pack (starter_v1)", path("starter_v1"))
    check("Group joins (group_v1)", lambda: group_word({step: (name, n) for step, name, n in funnel("since", "group_v1")}))
    check("Winter Bells (event_v1)", path("event_v1"))
    check("Coming back (return_v2, day_2 needs a night first)", path("return_v2"))
    check("New players who came back the next day (return_who)", came_back())
    for word, label in NEXT_DAY:
        check(f"Came back the next day, {label}", came_back(word))
    check("The path after the first wash (onboarding_v3)", path("onboarding_v3", first=26))
    check("The quests after the second cat, inside each (onboarding_v4)", path("onboarding_v4", first=39))
    check("Group gift, join seen by the server (gift_step, about a day behind)", gift_joins)
    say("### The Shop, tab by tab (custom events, about a day behind)")
    check("Tabs seen in a visit, most often", shop_most("shop_visit", "CustomField1"))
    check("Tabs opened, most often", shop_most("shop_tab", "CustomField1", 7))
    check("Tabs the Shop opened on", shop_most("shop_tab", "CustomField1", CustomField2=["opened_on"]))
    check("Visits with nothing tapped", shop_no_tap)
    check("Prices tapped, most often", shop_most("shop_tap", "CustomField1", CustomField3=["buy"]))
    check("Tabs a price was tapped from", shop_most("shop_tap", "CustomField2", CustomField3=["buy"]))
    check("Looked into, most often", shop_most("shop_tap", "CustomField1", CustomField3=["open", "info"]))
    say("### How first sessions end (custom events, about a day behind)")
    check("Left while loading (every session)", loading)
    check("Left in the first ten seconds", first_ten)
    check("Left in the first minute", ended_in(first_minute, FIRST_MINUTE))
    check("Left in minutes one to three", ended_in(one_to_three, FIRST_THREE))
    check("Step reached by those who left in minutes one to three", lambda: left_at(one_to_three))
    check("Left early by device", lambda: phones(first_minute))
    check("Stopped in the opening", stopped(OPENING))
    check("Stopped in the first customer's wash", stopped(FIRST_CUSTOMER))
    check("Last step reached, most often", lambda: most(events("since", "quit_point", "CustomField1")))
    check("Doing as they left", lambda: most(events("since", "session_end", "CustomField1", CustomField3=first)))
    washing = {"CustomField1": ["washing"], "CustomField3": first}
    check("Wash step as they left", lambda: most(events("since", "session_end", "CustomField2", **washing)))
    # The same for the weakest minutes alone (issue 5111), and how many cats those who stop after the first recap washed.
    early = {"CustomField1": chosen, "CustomField3": one_to_three}
    check("Doing as they left in minutes one to three", lambda: most(events("since", "session_end", "CustomField1", **early), 6))
    early = {"CustomField1": ["washing"], "CustomField3": one_to_three}
    check("Wash step as they left in minutes one to three", lambda: most(events("since", "session_end", "CustomField2", **early), 6))
    windows = {"CustomField1": ["window"], "CustomField3": one_to_three}
    check("Window open as they left in minutes one to three", lambda: shop_most("session_end", "CustomField2", **windows)())
    for step in ("first_quest_paid", "helpers_opened", "shampoo_bought"):
        check(f"Cats washed by those who stopped at {step}", washed_at(step))
    check("Stuck for half a minute at", lambda: most(events("since", "stuck", "CustomField1")))
    check("Left while a build ran, first sessions (build_wait)", lambda: builds("first"))
    check("Left while a build ran, later sessions (build_wait)", lambda: builds("later"))
    check("Left while far from their spa (leave_where)", far_from_spa)
    return failed


def ago(when, now):
    """How long ago a day (2026-12-24) was, in words."""
    gone = (now.date() - datetime.strptime(when, "%Y-%m-%d").date()).days
    names = "today,yesterday,two days ago,three days ago,four days ago,five days ago,six days ago".split(",")
    return names[gone] if 0 <= gone < len(names) else "a week or more ago"


def probe(api, now, say):
    """One line for each metric and each shape of the question: taken, or what the refusal is about. No values."""
    today = now.replace(hour=0, minute=0, second=0, microsecond=0)
    day, hour = timedelta(days=1), timedelta(hours=1)
    whole_hour = now.replace(minute=0, second=0, microsecond=0)
    shapes = [
        ("by day, to now", "OneDay", now - 3 * day, now, None),
        ("by day, whole days", "OneDay", today - 3 * day, today, None),
        ("by hour, whole hours", "OneHour", whole_hour - 24 * hour, whole_hour, None),
        ("by minute, one hour", "OneMinute", whole_hour - 2 * hour, whole_hour - hour, None),
        ("by day, split by place", "OneDay", today - 3 * day, today, "Place"),
        ("by hour, split by place version", "OneHour", whole_hour - 24 * hour, whole_hour, "PlaceVersion"),
    ]
    metrics = [metric for _, metric, *_ in PER_PLAYER + LEVELS]
    for metric in metrics + ["ClientFpsAvg", "ClientCrashRate15m", "PeakConcurrentPlayers", "ServerCrashCount"]:
        say(f"### {metric}")
        for label, granularity, start, end, cut in shapes:
            body = {"metric": metric, "granularity": granularity, "startTime": stamp(start), "endTime": stamp(end)}
            if cut:
                body["breakdown"] = [cut]
            try:
                say(f"- {label}: taken, " + ("with data" if numbers(api.ask(body)) else "no data"))
            except ApiError as error:
                say(f"- {label}: refused ({error})")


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
            "DailyActiveUsers": [series([48613, 51277])],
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
            "ClientFpsAvg": [series([44.871])],
            "ClientCrashRate15m": [series([0.0177])],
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
        failed = read(world(**kind), now, 3, out.append, "7")
        return out, failed

    def digits(text):  # what is left once the names we print ourselves are out
        for names in FUNNELS:
            for name in names:
                text = text.replace(name, "")
        for names in ("group_v1", *SHOPS, "starter_v1", "event_v1", "return_v2", "day_2", "onboarding_v3", "onboarding_v4"):
            text = text.replace(names, "")
        for known in ("last 3 hours", "v118", "v117", "Under2GB", "Over8GB", "HTTP 401", *PACE):
            text = text.replace(known, "")
        return [letter for letter in text if letter.isdigit()]

    def joins(*counts):
        return group_word({str(step): ("", count) for step, count in enumerate(counts, 1)})

    assert joins() == NO_DATA and joins(40).startswith(LOOK) and joins(40, 3).startswith(LOOK)
    assert joins(40, 12).startswith(BAD) and joins(40, 12, 1).startswith(OK)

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
    assert "playtime_v3: look" in text and not digits(text), text

    empty = {name: [] for name in ("PeakConcurrentPlayers", "DailyActiveUsers", "FunnelUserTotalCount")}
    text = "\n".join(lines(change={**empty, "ClientFpsP50": []})[0])
    assert f"Place versions: {NO_DATA}" in text and f"typical: {NO_DATA}" in text, text
    assert f"playtime_v3: {NO_DATA}" in text and f"Crashes on devices: {NO_DATA}" in text, text

    few = {
        "DailyActiveUsers": [series([23])],
        "FunnelUserTotalCount": [
            series([17], {"dimension": "FunnelStep", "value": "1", "displayValue": "4417"}),
            series([13], {"dimension": "FunnelStep", "value": "2"}),
        ],
    }
    text = "\n".join(lines(change=few)[0])
    assert f"Crashes on devices: {NO_DATA}" in text and "playtime_v3: ok: arriving\n" in text, text
    assert not digits(text), text

    counted = [
        series([9643], {"dimension": "FunnelStep", "value": "1", "displayValue": "picked 9643"}),
        series([4177], {"dimension": "FunnelStep", "value": "2", "displayValue": "4177 scrubbed"}),
    ]
    text = "\n".join(lines(change={"FunnelUserTotalCount": counted})[0])
    assert "between a step with no name and a step with no name" in text and not digits(text), text
    for name in ("4417", "picked 4177", "4177 picked", "picked_4177", "Step 1 picked 88", "picked (3)", "a@b.c", ""):
        assert safe(name) == "a step with no name", name
    for name in ("scrubbed", "min_30", "played_30s", "day_2", "wash20", "cat_2_done", "spa_tier_2_started", "customer_at_door"):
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

    said = b'{"done":true,"error":{"code":2001,"message":"Granularity 4177 is not supported for KEY-91357, 9643 left"}}'
    assert refusal(400, said) == "HTTP 400, code 2001, about granularity supported", refusal(400, said)
    assert refusal(400, b'{"code":4177,"message":"picked 9643"}') == "HTTP 400" == refusal(400, None)

    text, failed = lines(fail=refusal(400, b'{"error":{"code":2001,"message":"Universe 9643 is not eligible"}}'))
    text = "\n".join(text)
    assert failed == 0 and text.count(NOT_GIVEN) > 10 and not digits(text), text

    # the new players read: every count odd enough to be seen if it ever reached a line
    def still_there(cut, start, old):  # at the start, or half a minute or a minute in
        if cut is None:
            return {None: 947 if start else 850 if old else 636}
        return {"Phone": 613, "Tablet": 211, "a b 4177": 123} if start else {"Phone": 330, "Tablet": 204, "a b 4177": 102}

    ROBLOX = {
        "TotalSessionsEndedInBucket": still_there,
        "AverageSessionLengthMinutes": lambda cut, *_: {"US": 6.13, "BR": 2.17, "FR": 1.93} if cut else {None: 5.77},
        "ClientFpsP50": lambda *_: {"iOS": 57.3, "Android": 23.9},
        "ClientFpsP10": lambda *_: {"iOS": 57.3, "Android": 23.9},
        "ClientMemoryUsagePercentageP90": lambda *_: {"iOS": 0.613, "Android": 0.877},
        "DailyActiveUsers": lambda *_: {"US": 613, "BR": 211, "FR": 3},
    }

    # words: what the builds of each side call the first minute, "old", "new" or "both" (issue 4827)
    def players_world(first_minute, few=False, fail=None, words=("old", "old"), jo=None):
        def event(body):
            only = {one["dimension"]: one["values"] for one in body["filter"]}
            name, by = only["CustomEventName"][0], (body.get("breakdown") or [None])[0]
            if name.startswith("shop_"):
                return {
                    ("shop_visit", "CustomField1"): {"Only Featured": 613, "Featured-Codes": 211, "Codes 97": 5},
                    ("shop_visit", "CustomField2"): {"none": 641, "DoubleCoins": 83},
                    ("shop_tab", "CustomField1"): {"Featured": 811, "Codes": 211},
                    ("shop_tap", "CustomField1"): {"DoubleCoins": 83, "StarterPack": 19},
                    ("shop_tap", "CustomField2"): {"Featured": 97},
                }.get((name, by), {None: 1693})
            old = body["endTime"] < stamp(now)
            quick = 211 if old else first_minute
            if few:
                return {"joined": 7}
            if name == "session_end" and by == "CustomField3":
                said = words[0] if old else words[1]
                if only["CustomField1"] == ["loading"]:
                    return {"later_0_1m": 613} if said == "old" else {"later_0_10s": 613, "later_10_60s": 41}
                ten = 0 if said == "old" else quick // 3
                later = {"old": 0, "new": quick - ten, "both": 17}[said]
                minute = {"first_0_10s": ten, "first_10_60s": later, "first_0_1m": quick - ten - later}
                rest = {"first_1_3m": 97, "first_40m_up": 1693 - quick, "later_5_10m": 8317}
                return {band: count for band, count in {**minute, **rest}.items() if count}
            if name == "build_wait":
                if body["metric"] == "CustomEventSumValue":
                    return {"none": 90011, "third_tub": 9001, "garden": 80021}
                return {"none": 101, "third_tub": 47, "garden": 53}
            if name == "leave_where":
                return {"home": 1409, "far_under_1m": 83, "far_over_1m": 211 if old else 97}
            if by == "Platform":
                early = len(only["CustomField3"]) <= 3
                return {"Phone": 593 if early else 877, "Desktop": 11 if early else 816}
            return {
                ("session_end", "CustomField1"): {"idle": 1409, "loading": 23, "server_close": 977},
                ("session_end", "CustomField2"): {"scrub": 419, "rinse": 83},
                ("quit_point", "CustomField1"): {"box_landed": 613, "cat_taken": 89, "helper_hired": 991, "x 991": 5},
                ("step_time", "CustomField1"): {"joined": 1693},
                ("stuck", "CustomField1"): {"box_landed": 317},
            }.get((name, by), {None: 1693})

        def steps(body):
            only = {one["dimension"]: one["values"][0] for one in body["filter"]}
            old = body["endTime"] < stamp(now)
            if few:
                return {"1": ("joined", 7)}
            if only["FunnelName"] == "playtime_v3":
                if only.get("CustomField1", "tablet") == "phone":
                    return {"1": ("joined", 877), "4": ("1m", 877 - first_minute)}
                if only.get("CustomField2") in ("cats", "style", "other"):
                    return {"1": ("joined", 7)}
                if only.get("CustomField2") == "spa":
                    return {"1": ("joined", 811), "4": ("1m", 797), "6": ("played_3m", 397)}
                left = 211 if old else first_minute
                return {"1": ("joined", 1693), "4": ("1m", 1693 - left), "6": ("played_3m", 1597 - left), "8": ("played_5m", 613 if old else 547)}
            whole = {
                "3": ("carried 613", 613),
                "1": ("picked", 991),
                "2": ("in_tub", 877),
                "4": ("photo_taken", 611),
                "5": ("paid", 593),
                "14": ("spa_opened", 577),
                "15": ("first_goal_shown", 571),
                "16": ("wash_first_cats", 541),
                "26": ("helper_hired", 97),
            }
            # the new players washed on both sides of the update: a third of each step on wash_v4, the rest on wash_v3
            # and a third began on onboarding_v4 (issue 4601)
            if only["FunnelName"] in ("wash_v4", "onboarding_v4"):
                third = {step: (shown, count // 3) for step, (shown, count) in whole.items()}
                if only["FunnelName"] == "onboarding_v4":
                    third |= {"24": ("first_coins", 547 // 3), "25": ("first_recap_closed", 179), "26": ("first_quest_paid", 83 if old else 163)}
                    third["29"] = ("helper_hired", 73)
                return third
            if only["FunnelName"] in ("wash_v3", "onboarding_v3"):
                if only["FunnelName"] == "onboarding_v3":
                    whole |= {"24": ("first_coins", 547)}
                return {step: (shown, count - count // 3) for step, (shown, count) in whole.items()}
            # and met their first quest on each side of the switches crateGoalGone and questTen: a sixth on goals_v3, a sixth
            # on goals_v4 with a quest only it has (more did it than wash_first_cats, so it is never the furthest), the rest on goals_v2
            if jo and only["FunnelName"] == "goals_v4":
                return {"2": ("wash_first_cats", jo[0]), "3": ("hire_jo", jo[1])}
            if only["FunnelName"] in ("goals_v3", "goals_v4"):
                sixth = {step: (shown, count // 6) for step, (shown, count) in whole.items()}
                return sixth | ({"17": ("claim_daily_gift", 563)} if only["FunnelName"] == "goals_v4" else {})
            if only["FunnelName"] == "goals_v2":
                return {step: (shown, count - count // 3) for step, (shown, count) in whole.items()}
            return whole

        def call(method, url, key, body=None):
            if fail:
                raise ApiError(fail)
            if body["metric"] == "FunnelUserTotalCount":
                values = [
                    series([n], {"dimension": "FunnelStep", "value": v, "displayValue": shown})
                    for v, (shown, n) in steps(body).items()
                ]
            elif body["metric"] in ("CustomEventCount", "CustomEventSumValue"):
                cut = (body.get("breakdown") or [None])[0]
                values = [series([n], cut and {"dimension": cut, "value": v}) for v, n in event(body).items()]
            elif body["metric"] in ("ClientCrashCount", "OomUnexpectedExits", "PeakConcurrentPlayers"):
                kinds = ("118", "117") if body["breakdown"] == ["PlaceVersion"] else ("iOS", "Android")
                many = {"ClientCrashCount": (97, 41), "OomUnexpectedExits": (0, 0), "PeakConcurrentPlayers": (613, 877)}
                values = [
                    series([n], {"dimension": body["breakdown"][0], "value": kind})
                    for kind, n in zip(kinds, many[body["metric"]])
                ]
            elif body["metric"] in ROBLOX:
                cut = (body.get("breakdown") or [None])[0]
                first = [one for one in body.get("filter") or [] if one["dimension"] == "SessionTimeBucket"]
                found = ROBLOX[body["metric"]](cut, bool(first) and first[0]["values"] == ["0"], body["endTime"] < stamp(now))
                values = [series([n, n], cut and {"dimension": cut, "value": v}) for v, n in found.items()]
            elif body["metric"] == "DataStoreRequestsByStatus":
                cuts = {"OK": 9643, "Throttled": 41}
                values = [series([n], {"dimension": "DataStoreStatus", "value": v}) for v, n in cuts.items()]
            else:
                values = [series([0 if body["metric"] == "ServerCrashCount" else 73133])]
            return {"done": True, "response": {"values": values}}

        return Api("1", secret, call, lambda _: None)

    def players(**kind):
        out = []
        # the change is a day and seven hours back, so one whole day is after it
        failed = read_players(players_world(**kind), now, now - timedelta(hours=31, minutes=3), 3, out.append, "7")
        return "\n".join(out), failed

    text, failed = players(first_minute=641)
    assert failed == 0 and not digits(text), text
    assert "Left in the first minute: bad; more than before" in text, text
    assert "Left in minutes one to three: ok; no clear change from before" in text, text
    assert "New players: more an hour than before" in text and "store's answers: ok" in text, text
    assert "Gone within a minute of play: bad; more than before" in text, text
    assert "Gone before five minutes of play: more than before\n" in text, text
    assert "step by step: bad: lost before a step with no name; look: lost before in_tub" in text, text
    for name in GOALS:
        assert f"Main quests, one by one ({name}): bad: lost before a step with no name, helper_hired; look" in text, text
    assert "First minute by ad word: against players with no ad word, spa: fewer; with no ad word, more than" in text, text
    assert "one to three by ad word: against players with no ad word, spa: more; with no ad word, " in text, text
    recap = "against before (onboarding_v4): lost before first_quest_paid, fewer than before; lost before helper_hired, no clear"
    assert recap in text, text
    assert "Spa open but no goal card: ok" in text and "never paid for a wash: bad" in text, text
    assert "wash paid but first quest not counted: ok" in text, text
    assert "three minutes, first quest not counted: bad" in text, text
    assert "five minutes, first quest not counted: ok" in text, text
    assert text.count("look: more on phone") == 3 and "Wash step as they left: scrub, then rinse" in text, text
    assert "most often: helper_hired, then box_landed, then cat_taken" in text, text
    assert text.count("look: faster than with nothing building on third_tub; most often on garden, then third_tub") == 2, text
    assert "Left while far from their spa (leave_where): some; fewer than before" in text, text
    assert "- played_3m: half have wash_first_cats, most have" in text, text
    assert f"- played_10m: {NO_DATA}" in text, text
    assert "New players gone in the first half minute: bad; more than before" in text, text
    assert "first half minute by age: look: more on Phone; before: more on Phone; Phone no clear change from before\n" in text, text
    assert "Crashes on devices by system: look: more on iOS" in text and "Out of memory by system: ok: none" in text, text
    assert "typical, by system: bad: Android; ok: iOS" in text and "tenth, by system: look: Android; ok: iOS" in text, text
    assert "Crashes on devices by version, the days before too: look: more on v118" in text, text
    assert "Short visits by country: look: short for BR; most players: US, BR" in text, text
    assert "Tabs seen in a visit, most often: Only Featured, then Featured-Codes, then one with no name" in text, text
    assert "Visits with nothing tapped: most visits" in text, text
    assert "Prices tapped, most often: DoubleCoins, then StarterPack" in text, text
    assert "session_end today" in text, text
    for name in ("4177", "Phone 4177", "4177 Phone", "a b 4177", "Codes 97", "Phone4177", "US (3)", ""):
        assert called(name) == "one with no name", name
    for name in ("Only Featured", "Featured-Codes", "US", "Age16AndOverToUnder18", "2GBTo4GB", "Over8GB", "Desktop"):
        assert called(name) == name, name
    # the first 10 seconds (issue 4827): the first minute reads the same whichever words the builds send
    assert f"first ten seconds: {NO_DATA}, or no build that counts them yet" in text, text
    for words, ten in (
        (("new", "new"), "look; more than before; by device look: more on phone; doing as they left: idle"),
        (("old", "new"), "look; not counted before; by device"),
        (("both", "new"), "look; not counted before; by device"),
        (("old", "both"), "look; reads too low, older servers do not count them; by device"),
    ):
        text, failed = players(first_minute=641, words=words)
        assert failed == 0 and not digits(text), text
        assert "Left in the first minute: bad; more than before" in text, text
        assert f"Left in the first ten seconds: {ten}" in text, text
        assert "with the save still loading, new or not: more players than these" in text, text
    # the Hire Jo pass mark (issue 5077): both edges, one player under the fewest it takes, and no player at the wash
    for jo, word in (
        ((1000, 530), OK),
        ((1000, 529), LOOK),
        ((1000, 480), LOOK),
        ((1000, 479), BAD),
        ((200, 0), BAD),
        ((199, 199), NO_DATA),
        ((0, 0), NO_DATA),
    ):
        text, failed = players(first_minute=641, jo=jo)
        assert failed == 0 and not digits(text), text
        assert f"against its pass mark (goals_v4): {word}\n" in text, (jo, text)
    # our own counts (issue 4826): Roblox has none of these since the change, our store has them
    rules = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/shared/EventTallyRules.luau")
    with open(rules, encoding="utf-8") as file:
        source = file.read()
    listed = re.search(r"local events: [^=]*= \{(.*?)\n\}", source, re.S).group(1)
    assert sorted(re.findall(r"^\t(\w+) = \{", listed, re.M)) == sorted(TALLIED), listed
    assert f'EventTallyRules.STORE = "{Tally.STORE}"' in source

    # a busy Roblox, while asking and while waiting for the answer (issue 5118)
    def busy_api(*answers):
        left, waits = list(answers), []

        def call(method, url, key, body=None):
            one = left.pop(0)
            if isinstance(one, str):
                raise ApiError(one)
            return one

        return Api("1", secret, call, waits.append), left, waits

    many, later, done = "HTTP 429", {"path": "x"}, {"done": True, "response": {"values": [7]}}
    api, left, waits = busy_api(many, many, later, many, many, many, many, many, done)
    assert api.ask({}) == [7] and not left and sum(waits) < 420, waits
    for answers in ((many,) * 6, ("HTTP 503",) * 3, (many, many, many, "HTTP 503"), ("HTTP 403",), (later, "HTTP 403")):
        api, left, _ = busy_api(*answers)
        try:
            api.ask({})
        except ApiError as error:
            assert str(error) == answers[-1] and not left, (answers, error)
        else:
            raise AssertionError(answers)

    def store(rows, busy=0, fail=None):
        left = [busy]

        def call(method, url, key, body=None):
            assert (method, body) == ("GET", None)
            if fail:
                raise ApiError(fail)
            if left[0] > 0:
                left[0] -= 1
                raise ApiError("HTTP 429")
            if not url.endswith("/data-stores/EventTally_v1/entries/2026-12-25T09"):
                raise ApiError("HTTP 404")
            return {"value": {"counts": rows}}

        return Tally("1", secret, now - timedelta(days=5), now, call, lambda _: None)

    counted = {
        "session_end|idle|none|first_0_10s|phone": 613,
        "session_end|idle|none|first_5_10m|computer": 877,
        "session_end|server_close|none|first_0_10s|phone": 9643,
        "leave_where|town|far_over_1m|first_3_5m|": 877,
        "leave_where|own_spa|home|first_3_5m|": 613,
        "shop_visit|Only Codes|none|none|": 4177,
        "quit_point|box_landed|phone||": 3,
        "quit_when|cat_taken|first_1_3m|idle|": 613,
        "quit_when|cat_taken|first_1_3m|carrying|": 211,
        "quit_when|cat_mud_off|first_1_3m|washing|": 877,
        "quit_when|spa_opened|first_1_3m|server_close|": 9643,
        "quit_when|box_landed|first_10_60s|idle|": 4177,
        "more": 5,
    }
    mine = store(counted, busy=2)
    span = (now - timedelta(hours=4), now)
    assert mine.counts(*span, "session_end", "Platform", {"CustomField1": ["idle"]}) == {"phone": 613, "computer": 877}
    assert mine.counts(now, now, "session_end", "Platform", {}) == {}
    out = []
    since = now - timedelta(hours=31, minutes=3)
    failed = read_players(players_world(first_minute=0, few=True), now, since, 3, out.append, "7", mine)
    text = "\n".join(out)
    assert failed == 0 and not digits(text), text
    assert "counts of the custom events: arriving, up to the last few hours; read from it: session_end, leave_where, " in text, text
    assert "Left in the first ten seconds: bad; not counted before; by device look: more on phone; doing as they left: idle" in text, text
    assert "Left while far from their spa (leave_where): many; too few players to compare" in text, text
    assert "Tabs seen in a visit, most often: Only Codes\n" in text, text
    assert "left in minutes one to three: cat_mud_off (washing), then cat_taken (idle)\n" in text, text
    assert f"(comeBackReal): {NO_DATA}, the first is due a day after a player leaves\n" in text, text
    # the daily come back message (issue 5299)
    went, tried = {"come_back|sent|comeBack||": 877, "come_back|sent|gift_ready||": 3}, {"come_back|retry|comeBack||": 4177}
    refused, right = {"come_back|refused|gift_ready||": 613}, {"come_back|joined|as_said||": 613}
    for rows, word in (
        (went, f"{OK}: going out (coins and gift); none refused; nobody it was sent to is back yet; no tap seen yet"),
        ({**went, **refused, **right, "notify_join|gift_ready|||": 41777},
         f"{OK}: going out (coins and gift); refused for some players; joins pay what it said; tapped"),
        ({**went, **tried}, f"{LOOK}: going out (coins and gift); none refused"),
        ({**tried, **refused}, f"{BAD}: none went out, Roblox took none"),
        ({**went, **right, "come_back|joined|differs||": 1}, f"{BAD}: a join paid something else"),
    ):
        out = []
        failed = read_players(players_world(first_minute=0, few=True), now, since, 3, out.append, "7", store(rows))
        text = "\n".join(out)
        assert failed == 0 and not digits(text) and f"(comeBackReal): {word}" in text, (word, text)
    # the same store where Roblox has more: Roblox is read
    out = []
    read_players(players_world(first_minute=641), now, since, 3, out.append, "7", store({"leave_where|town|far_over_1m|first_3_5m|": 5}))
    text = "\n".join(out)
    assert "read from it: none, Roblox has as many" in text and "(leave_where): some; fewer than before" in text, text
    try:
        store({}, fail="HTTP 403")
        raise AssertionError("a refused store must say so")
    except ApiError as error:
        assert str(error) == "HTTP 403"

    # who comes back the next day (issue 5300). The change is at 5 AM on the 24th: the days from the 25th are after it, a day
    # before it needs its next day over by the 24th, and a day whose next day is not over yet is in neither.
    def next_day(before, after, not_over=None, days=5):
        found = {}

        def add(joined, new, back, words):
            first, again = found.setdefault(joined, {}), found.setdefault(joined + timedelta(days=1), {})
            late = f"return_who|first_day|{words}|after_midnight|"
            first[f"return_who|first_day|{words}|same_day|"] = new + 4177 - 97
            first[f"return_who|taken_back|{words}|same_day|"] = 4177
            again[late] = 97
            again[f"return_who|next_day|{words}|same_day|"] = back

        change = datetime(2026, 12, 24, 5, tzinfo=timezone.utc)
        for day_, side in ((21, before), (23, {"over_10m-gift-helper": (0, 9643)}), (25, after), (26, not_over or {})):
            for words, (back, new) in side.items():
                add(datetime(2026, 12, day_, 9, tzinfo=timezone.utc), new, back, words)

        def call(method, url, key, body=None):
            hour_ = datetime.strptime(url.rsplit("/", 1)[1], "%Y-%m-%dT%H").replace(tzinfo=timezone.utc)
            if hour_ not in found:
                raise ApiError("HTTP 404")
            return {"value": {"counts": found[hour_]}}

        # return_who is all that is in this store; the other lines read Roblox's made up answers
        read_at, out = datetime(2026, 12, 27, 12, tzinfo=timezone.utc), []
        mine = Tally("1", secret, change - timedelta(days=days, hours=1), read_at, call, lambda _: None)
        failed = read_players(players_world(first_minute=0, few=True), read_at, change, days, out.append, "7", mine)
        text = "\n".join(line for line in out if "ame back the next day" in line)
        assert failed == 0 and text.count("\n") == len(NEXT_DAY) and not digits(text), text
        return text

    short, busy = "under_3m-no_gift-no_helper", "over_10m-gift-helper"
    text = next_day({short: (41, 613), busy: (83, 419)}, {short: (43, 613), busy: (211, 419)}, {busy: (0, 9643)})
    assert "New players who came back the next day (return_who): more than before\n" in text, text
    assert "played under three minutes: fewer than of the others; no clear change from before\n" in text, text
    assert "played over ten minutes: more than of the others; more than before\n" in text, text
    assert "daily gift claimed: more" in text and "daily gift not claimed: fewer" in text and "no helper hired: fewer" in text, text
    assert f"three to ten minutes: {NO_DATA}, a first day counts once its next day is over" in text, text
    text = next_day({short: (211, 613)}, {short: (97, 613)})
    assert "(return_who): fewer than before\n" in text and "minutes: too few others to compare; fewer than before\n" in text, text
    assert "(return_who): no clear change from before\n" in next_day({short: (97, 613)}, {short: (101, 613)})
    assert "(return_who): too few players to compare with before\n" in next_day({short: (1, 7)}, {short: (97, 613)})
    assert "(return_who): not counted before\n" in next_day({}, {short: (97, 613)})
    assert "(return_who): not counted before\n" in next_day({short: (97, 613)}, {short: (97, 613)}, days=2)  # a day half read
    for after in ({short: (3, 7)}, {}):  # too few, and none whose next day is over
        text = next_day({short: (97, 613)}, after, {short: (0, 9643)})
        assert text.count(NO_DATA) == len(NEXT_DAY) + 1, text

    text, failed = players(first_minute=100)
    assert failed == 0 and "Left in the first minute: ok; fewer than before" in text and not digits(text), text
    text, failed = players(first_minute=0, few=True)
    assert failed == 0 and text.count(NO_DATA) > 8 and not digits(text), text
    text, failed = players(first_minute=0, fail="HTTP 401")
    assert failed == text.count("could not be read (HTTP 401)") > 10 and not digits(text), text

    out = []
    probe(world(), now, out.append)
    probe(world(fail="HTTP 400"), now, out.append)
    text = "\n".join(out)
    assert "- by day, to now: taken, with data" in text and "- by day, to now: refused (HTTP 400)" in text, text
    for known in ("HTTP 400", "P90", "P50", "P10", "15m"):
        text = text.replace(known, "")
    assert not digits(text), text

    text, failed = lines(fail="HTTP 401")
    text = "\n".join(text)
    assert failed == text.count("could not be read (HTTP 401)") > 10 and secret not in text, text
    print("health self test passed: words only, in good, bad, empty, small and refused answers.")


def main():
    global DEEP
    DEEP = "--selftest" not in sys.argv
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

    api, now = Api(universe, key), datetime.now(timezone.utc)
    if "--probe" in sys.argv[1:]:
        say("## Which questions Roblox takes")
        probe(api, now, say)
        return
    since = os.environ.get("SINCE", "").strip()
    if since:
        try:
            when = datetime.strptime(since.rstrip("Z"), "%Y-%m-%dT%H:%M").replace(tzinfo=timezone.utc)
        except ValueError:
            sys.exit("SINCE is a UTC minute, such as 2026-12-25T02:57.")
        if not now - timedelta(days=27) <= when <= now - timedelta(hours=1):
            sys.exit("SINCE is between 27 days and 1 hour ago.")
        say(f"## New players since {stamp(when)}, against the {days} days before, in words")
        tally, unread = None, 0
        try:
            tally = Tally(universe, os.environ.get("TALLY_KEY", ""), when - timedelta(days=int(days), hours=1), now)
        except ApiError as error:
            unread = 1
            say(f"- Our own counts of the custom events: could not be read ({error})")
        failed = unread + read_players(api, now, when, int(days), say, os.environ.get("PLACE_ID", ""), tally)
    else:
        say(f"## Health, the last {days} days, in words")
        failed = read(api, now, int(days), say, os.environ.get("PLACE_ID", ""))
    if failed:
        sys.exit("Some checks could not be read: their lines are above.")


if __name__ == "__main__":
    main()
