"""Pull one person's own messages out of saved project chat pages, one line each, oldest first.

For the repeat pass (skill repeat-pass, issue 4245). A page of the coordinator chat is about 50 KB, most of it the
coordinator's own posts. A read of the chat that is too big to show is saved to a file by the session; this keeps
only the owner's lines from those files, so a week of chat costs a few KB to read instead of several hundred.

  python3 -I library/_tools/chatwords.py <saved page.json> [more pages] [--grep WORDS]

Each page file is what the chat read tool saved: a JSON list with one text item that holds {"messages": [...],
"cursor": "..."}. Prints "<time> | <message>" for every message a person wrote, then the cursor of the last page
on stderr (pass it to the next read). --grep keeps only lines with one of the comma separated words, any case.
Reads files only: no network, nothing written. Template: yes (no game names in the code).
"""
import json
import re
import sys


def messages(path: str) -> tuple[list, str]:
    raw = json.load(open(path, encoding="utf-8"))
    text = raw[0]["text"] if isinstance(raw, list) else json.dumps(raw)
    starts = [i for i in (text.find('{"messages"'), text.find('{"reply_to_note"')) if i >= 0]
    if not starts:
        return [], ""
    page = json.JSONDecoder().raw_decode(text[min(starts):])[0]
    return page.get("messages", []), page.get("cursor", "")


def clean(body: str) -> str:
    """One line, without the upload notice the chat adds to a message that has a picture."""
    body = re.sub(r"<untrusted-uploads.*?</untrusted-uploads[^>]*>", "(picture)", body, flags=re.S)
    return re.sub(r"\s+", " ", body).strip()


def main(argv: list[str]) -> int:
    words: list[str] = []
    if "--grep" in argv:
        at = argv.index("--grep")
        words = [w.strip().lower() for w in argv[at + 1].split(",") if w.strip()]
        argv = argv[:at] + argv[at + 2:]
    if not argv:
        print(__doc__)
        return 64
    cursor = ""
    for path in argv:
        found, cursor = messages(path)
        for m in found:
            if m.get("author") != "user":
                continue
            line = clean(m.get("body") or "")
            if words and not any(w in line.lower() for w in words):
                continue
            print(f"{m.get('created_at', '')} | {line}")
    print(f"next cursor: {cursor}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
