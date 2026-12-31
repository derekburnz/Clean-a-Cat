#!/usr/bin/env python3
"""Sets up the build finished notification's key without anyone pasting it (Derek, 2026-11-26, q2-notifykey).

Reads the keys already saved as GitHub secrets (OWNER_KEY, ROBLOX_GROUP_KEY), asks Roblox what each may do (API key
introspection), and with ACTION=install saves the first key that can send user notifications and do nothing else
(issue 5413; with no such key it writes nothing, and the secret already saved stays as it is) as the experience
secret CleanACat_NotifyKey (Open Cloud secrets store: a LibSodium sealed box with the experience's public key).
NotifyService reads that secret with HttpService:GetSecret. No key is ever printed: only each key's name, whether it
is enabled, and its scope names and operations.

  KEY_OWNER, KEY_GROUP   the keys (either may be empty)
  UNIVERSE_ID            the experience id (not secret)
  ACTION                 check (default), install, or string: find or make the notification string STRING_NAME
                         (the open cloud notification-string API, experimental) and print its id, which is public
                         and goes in NotifyRules.MESSAGE_IDS (build_done), HOTEL_MESSAGE_IDS (hotel_ready),
                         COMEBACK_MESSAGE_IDS (away_coins), GIFT_MESSAGE_IDS (gift_ready)
                         or EVENT_MESSAGE_IDS (event_next), EXPEDITION_MESSAGE_IDS (expedition_back)
  STRING_NAME            string: which string, a key of STRINGS (default build_done)

  --selftest             the install rule against a pretend Roblox, no network (issue 5413)
"""
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

SECRET_ID = "CleanACat_NotifyKey"
NOTIFY_SCOPE = "user.user-notification"
# The only host NotifyService calls: a script that tries to send the secret anywhere else is refused (Review-QA on #769).
SECRET_DOMAIN = "apis.roblox.com"
# The strings NotifyService sends, by name: 99 characters at most, no false urgency (Roblox's notification
# guidelines). NotifyService fills {buildName}; hotel_ready (issue 1049, switch hotelNotify) has no parameters.
STRINGS = {
    "build_done": "Your {buildName} is ready! Come back and show it off.",
    "hotel_ready": "Your hotel guests are ready to check out! Come back to say goodbye.",
    # away_coins (issue 2298, switch comeBackNotify): NotifyService fills {coins} with the window cats' tips paid on return.
    # event_next (issue 3406, switch eventNotify): sent when the next live event starts; no parameters.
    "event_next": "A new event is starting in Clean a Cat! Come and join in.",
    "away_coins": "Your spa earned {coins} coins while you were away! Come back and collect them.",
    # gift_ready (issue 5299, switch comeBackReal): NotifyService fills {gift} with the daily gift that waits ("Epic
    # Dragon pet", "3 Star Crates"), so the words fit one and many.
    "gift_ready": "Your free gift is ready in Clean a Cat: {gift}! Come and get it.",
    # expedition_back (issue 3655, switch expeditionNotify): a Hard or Extreme crew is back; no parameters.
    "expedition_back": "Your pets are back from their expedition! Come see what they found.",
}
STRING_NAME = (os.environ.get("STRING_NAME") or "build_done").strip()
if STRING_NAME not in STRINGS:
    print(f"STRING_NAME must be one of {', '.join(STRINGS)}")
    sys.exit(1)
STRING_CONTENT = STRINGS[STRING_NAME]
MAX_PAGES = 10  # the list is only a handful of strings; a cap keeps a bad cursor from looping
API = "https://apis.roblox.com"


def call(method, url, key=None, body=None):
    data = json.dumps(body).encode() if body is not None else None
    headers = {"Content-Type": "application/json"}
    if key:
        headers["x-api-key"] = key
    for wait in (5, 10, 20, 0):
        req = urllib.request.Request(url, data=data, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=30) as res:
                text = res.read().decode() or "{}"
                return res.status, json.loads(text)
        except urllib.error.HTTPError as err:
            text = err.read().decode()
            if err.code in (429, 500, 502, 503, 504) and wait:
                time.sleep(wait)
                continue
            try:
                return err.code, json.loads(text or "{}")
            except ValueError:
                return err.code, {"message": text[:300]}
        except urllib.error.URLError as err:
            if wait:
                time.sleep(wait)
                continue
            return 0, {"message": str(err.reason)}
    return 0, {}


def scopes_of(info):
    found = []
    for scope in info.get("scopes") or []:
        name = str(scope.get("name") or scope.get("scopeType") or "?")
        ops = scope.get("operations") or []
        found.append((name, [str(op) for op in ops]))
    return found


def can(scopes, word, op_words=("write", "create", "post")):
    # `word` must name the scope itself: "user.user-notification" (sending), "universe.secret", "notification-string"
    for name, ops in scopes:
        if word in name.lower():
            if not ops or any(any(w in op.lower() for w in op_words) for op in ops):
                return True
    return False


def only_notifications(scopes):
    # (issue 5413) every scope must be the sending one by its exact name: an unknown name counts as more, so it is refused
    return bool(scopes) and all(name == NOTIFY_SCOPE for name, _ in scopes)


def main():
    universe = os.environ.get("UNIVERSE_ID", "").strip()
    action = os.environ.get("ACTION", "check").strip()
    # the group's key first: it is the one saved in the game, so the owner's own key stays out of it when it can
    keys = [("ROBLOX_GROUP_KEY", os.environ.get("KEY_GROUP", "")), ("OWNER_KEY", os.environ.get("KEY_OWNER", ""))]
    summary = []
    notify_key = None
    install_key = None
    secret_key = None
    string_key = None
    for label, key in keys:
        if not key:
            summary.append(f"- {label}: not set")
            continue
        status, info = call("POST", f"{API}/api-keys/v1/introspect", body={"apiKey": key})
        if status != 200:
            summary.append(f"- {label}: introspection failed (HTTP {status}: {info.get('message', '')})")
            continue
        scopes = scopes_of(info)
        usable = info.get("enabled", True) and not info.get("expired", False)
        notify = usable and can(scopes, NOTIFY_SCOPE)
        secrets = usable and can(scopes, "universe.secret")
        strings = usable and can(scopes, "notification-string")
        summary.append(
            f"- {label} ({info.get('name', '?')}): enabled {info.get('enabled')}, expired {info.get('expired')}, "
            f"notifications {'yes' if notify else 'no'}, secrets store {'yes' if secrets else 'no'}, "
            f"notification strings {'yes' if strings else 'no'}"
        )
        for name, ops in scopes:
            summary.append(f"  - {name}: {', '.join(ops) if ops else '(all)'}")
        if notify and notify_key is None:
            notify_key = (label, key)
        if notify and only_notifications(scopes) and install_key is None:
            install_key = (label, key)
        if secrets and secret_key is None:
            secret_key = (label, key)
        if strings and string_key is None:
            string_key = (label, key)

    result = 0
    if notify_key is None:
        summary.append("No key can send user notifications: add the User Notification API with write to one of them.")
        result = 1
    else:
        summary.append(f"{notify_key[0]} can send notifications.")
    if action == "install" and notify_key is not None:
        if install_key is None:
            summary.append(
                "Install saves only a key that can send notifications and do nothing else, and none of these is one. "
                "Nothing was saved: the game keeps the key it has."
            )
            result = 1
        elif secret_key is None:
            summary.append("No key can write the secrets store: add the Secrets Store API with write to one of them.")
            result = 1
        else:
            try:
                from nacl import public  # PyNaCl, installed by the workflow
            except ImportError:
                print("::error::PyNaCl is missing")
                return 1
            status, pk = call("GET", f"{API}/cloud/v2/universes/{universe}/secrets/public-key", key=secret_key[1])
            if status != 200 or "secret" not in pk:
                summary.append(f"Could not read the experience's public key (HTTP {status}: {pk.get('message', '')}).")
                result = 1
            else:
                box = public.SealedBox(public.PublicKey(base64.b64decode(pk["secret"])))
                sealed = base64.b64encode(box.encrypt(install_key[1].encode())).decode()
                body = {"id": SECRET_ID, "secret": sealed, "key_id": pk.get("key_id"), "domain": SECRET_DOMAIN}
                status, answer = call("POST", f"{API}/cloud/v2/universes/{universe}/secrets", key=secret_key[1], body=body)
                if status == 409 or (status >= 400 and "exist" in json.dumps(answer).lower()):
                    status, answer = call(
                        "PATCH",
                        f"{API}/cloud/v2/universes/{universe}/secrets/{SECRET_ID}",
                        key=secret_key[1],
                        body={"secret": sealed, "key_id": pk.get("key_id"), "domain": SECRET_DOMAIN},
                    )
                if 200 <= status < 300:
                    summary.append(
                        f"Saved {install_key[0]} as the experience secret {SECRET_ID} of {universe} (with {secret_key[0]}), "
                        f"usable only for {SECRET_DOMAIN}."
                    )
                elif status == 400 and "domain" in json.dumps(answer).lower():
                    # Never saved without its domain: a secret without one could be sent to any host.
                    summary.append(
                        f"Roblox refused the domain field (HTTP 400: {answer.get('message', '')}). Nothing was saved. "
                        f"Create the secret {SECRET_ID} by hand with domain {SECRET_DOMAIN} instead."
                    )
                    result = 1
                else:
                    summary.append(f"Saving the secret failed (HTTP {status}: {answer.get('message', '')}).")
                    result = 1

    if action == "string":
        if string_key is None:
            summary.append("No key can write notification strings: add universe.notification-string to one of them.")
            result = 1
        else:
            base = f"{API}/notifications/v1/developer-configuration"
            # Look through every page of the list first. Make the string only when the list answered fully and had
            # no build_done: a failed or cut short list must never make a duplicate on each run.
            found = None
            listed_ok = True
            cursor = ""
            seen = set()
            for _ in range(MAX_PAGES):
                query = f"UniverseId={universe}&Count=50" + (f"&Cursor={urllib.parse.quote(cursor)}" if cursor else "")
                status, listed = call("GET", f"{base}/experience-notifications-list?{query}", key=string_key[1])
                if status != 200:
                    summary.append(
                        f"Could not list the notification strings (HTTP {status}: {listed.get('message', '')}),"
                        " so nothing was made."
                    )
                    listed_ok = False
                    break
                for item in listed.get("notificationStringConfigs") or []:
                    if item.get("name") == STRING_NAME:
                        found = item
                cursor = listed.get("nextPageToken") or listed.get("nextPageCursor") or ""
                if found is not None or not cursor:
                    break
                if cursor in seen:
                    summary.append("The notification string list repeated a page, so nothing was made.")
                    listed_ok = False
                    break
                seen.add(cursor)
            else:
                summary.append(f"The notification string list ran past {MAX_PAGES} pages, so nothing was made.")
                listed_ok = False
            if not listed_ok:
                result = 1
            if found is None and listed_ok:
                status, made = call(
                    "POST",
                    f"{base}/create-notification",
                    key=string_key[1],
                    body={"name": STRING_NAME, "content": STRING_CONTENT, "universeId": int(universe)},
                )
                if status == 200 and made.get("id"):
                    found = {"id": made["id"], "name": STRING_NAME, "content": STRING_CONTENT}
                    summary.append(f"Made the notification string {STRING_NAME} (with {string_key[0]}).")
                else:
                    summary.append(f"Making the notification string failed (HTTP {status}: {made.get('message', '')}).")
                    result = 1
            elif found is not None:
                summary.append(f"The notification string {STRING_NAME} already exists.")
            if found is not None:
                table = {
                    "hotel_ready": "HOTEL_MESSAGE_IDS",
                    "away_coins": "COMEBACK_MESSAGE_IDS",
                    "gift_ready": "GIFT_MESSAGE_IDS",
                    "event_next": "EVENT_MESSAGE_IDS",
                    "expedition_back": "EXPEDITION_MESSAGE_IDS",
                }.get(
                    STRING_NAME, "MESSAGE_IDS"
                )
                summary.append(f"Message id for NotifyRules.{table}[{universe}]: {found['id']}")
                summary.append(f"Text: {found.get('content', '')}")

    text = "\n".join(summary)
    print(text)
    step = os.environ.get("GITHUB_STEP_SUMMARY")
    if step:
        with open(step, "a") as out:
            out.write(f"## Notification key ({action}, experience {universe})\n\n{text}\n")
    return result


def selftest():
    # Runs main() against a pretend Roblox and records each write. PyNaCl is pretended too: CI does not install it here.
    import contextlib
    import io
    import types

    send = {"name": NOTIFY_SCOPE, "operations": ["write"]}
    read = {"name": NOTIFY_SCOPE, "operations": ["read"]}
    store = {"name": "universe.secret", "operations": ["write"]}
    fake = types.ModuleType("nacl")
    fake.public = types.SimpleNamespace(
        PublicKey=lambda raw: raw, SealedBox=lambda _: types.SimpleNamespace(encrypt=lambda raw: b"sealed:" + raw)
    )
    cases = [
        # what it shows, the group key's scopes, the owner key's scopes, action, exit code, the key saved
        ("a key that can do more is refused", [send, store], [store], "install", 1, None),
        ("a narrow key is saved", [send], [store], "install", 0, "group"),
        ("a narrow key with read is saved", [send, read], [store], "install", 0, "group"),
        ("the narrow key is picked over the wide one", [send, store], [send], "install", 0, "owner"),
        ("an unnamed scope counts as more", [send, {}], [store], "install", 1, None),
        ("a key that only reads is not saved", [read], [store], "install", 1, None),
        ("check passes with a wide key and writes nothing", [send, store], [store], "check", 0, None),
    ]
    global call
    real_call, real_env, real_nacl = call, dict(os.environ), sys.modules.get("nacl")
    bad = 0
    try:
        sys.modules["nacl"] = fake
        os.environ.pop("GITHUB_STEP_SUMMARY", None)
        for what, group, owner, action, want_code, want_saved in cases:
            writes = []

            def pretend(method, url, key=None, body=None):
                if url.endswith("/introspect"):
                    return 200, {"enabled": True, "scopes": group if body["apiKey"] == "group" else owner}
                if method == "GET":
                    return 200, {"secret": base64.b64encode(b"k").decode(), "key_id": "1"}
                writes.append(base64.b64decode(body["secret"]).decode().removeprefix("sealed:"))
                return 200, {}

            call = pretend
            os.environ.update(KEY_GROUP="group", KEY_OWNER="owner", ACTION=action, UNIVERSE_ID="1")
            with contextlib.redirect_stdout(io.StringIO()):
                code = main()
            if code != want_code or writes != ([want_saved] if want_saved else []):
                bad += 1
                print(f"FAIL {what}: exit {code}, {len(writes)} write(s)")
    finally:
        call = real_call
        os.environ.clear()
        os.environ.update(real_env)
        if real_nacl is None:
            sys.modules.pop("nacl", None)
        else:
            sys.modules["nacl"] = real_nacl
    print(f"notify-key selftest: {len(cases) - bad} of {len(cases)} passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(selftest() if "--selftest" in sys.argv[1:] else main())
