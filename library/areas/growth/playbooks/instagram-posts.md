# Playbook: Instagram posts (hook, script timing, caption, results)

Checks for a reel or post before it goes to Derek as a draft, and for the read after it posts. They come from an outside skill pack, github.com/Jakeschincariol/instagram-agent-skill (MIT, read at commit d03c56b on 2026-12-23, issue 4104), cut down to what fits a kids' Roblox game. Nothing from it is installed. Notes on the whole pack: `../transcripts/2026-12-23/instagram-agent-skill-notes.md`.

Weight: this is one creator's advice (DEV opinion), not Instagram's word and not our own numbers. Where it meets `short-video-format.md`, Derek's calls or our own results, those win. Platform numbers go stale: check a limit before leaning on it.

## 1. The hook check (before any picture is made)
A video has two hooks that land together: the first spoken line and the first words on screen. Write them as two lines. The screen line is the shorter one, six words or fewer, and it is on screen at frame 1.

Write three hooks in three different shapes (section 2), not three rewrites of one. Then throw out any that fail these:
- **5 to 12 words,** said in about 2 seconds, never past 3. Under 60 characters on screen.
- **Something concrete:** a number, a name or a thing you can picture ("four years", "the muddiest cat in town"). "So dirty" is not concrete.
- **The point is in the first three words.** No greeting, no "in this video", no "today", no "have you ever", no "stop scrolling", no emoji or tag in the hook.
- **Something is at stake or changes.** A cat that was one way and ends another.
- **The first frame moves.** A still shot with no text at 0 s wastes both hooks.
- **Only our game could say it.** If the line fits any pet game, it is not the hook yet.

What this check can and cannot do (the pack's own test on 74 real hooks): it catches weak hooks well, and it cannot pick the winner between two decent ones. Only being concrete told hits from misses. So use it to kill bad hooks, then let the results table pick.

## 2. Hook shapes that fit our videos
Our words for the pack's formulas that suit a cat washing game and a young audience. Log which shape each video used (section 6).

| Shape | Our kind of line | Watch out |
|---|---|---|
| Before and after | Muddy cat, cut, fluffy cat | Name one thing that changed |
| Cold open | The sponge is already on the cat at 0 s | A payoff slower than a few seconds: cut to it |
| Mid story start | "...and that is when the owner walked in" | Fill in the start by about 8 s |
| The reveal | "This is the new Cat Hotel" | Say what it changes for the player |
| Numbered with a favourite | "3 cats, and number 2 is the one nobody picks" | Never more than 7 |
| Head to head | "Mud cat or paint cat: which would you wash first?" | Pick a side at the end |
| A real question | A player's own question, in their words | Do not tidy the wording |
| The count | "I washed 100 cats. Here is the dirtiest" | Show the real screen |
| A real number | A real in-game odds number | Only the true number, shown as the game shows it |
| The biggest | "The dirtiest cat in town" | The answer must be a real thing, not a mood |

Left out on purpose: shapes built on money lost, insider secrets, deadlines and "you are doing it wrong". They do not fit kids, and a deadline is only fair when it is a real event end date.

## 3. Script timing (before the voice is made)
- Count the words. At a normal read, 165 words is one minute: a 30 s video is about 80 words. Our Kokoro voices may read slower, so time one real line first.
- **No beat over 4 seconds** without the picture changing.
- **No run of three lines with nothing concrete** in them.
- **Deliver what the hook promised before the halfway mark,** then one small ask at the end. One ask, never two.
- **Loop:** the last line repeats one word from the hook, so a replay starts clean.
- 15 to 45 seconds is the pack's working range. Under 7 seconds only the loop count goes up. Ours stay at 25 to 40 (`short-video-format.md`).
- One idea per video. Two ideas are two videos.

## 4. Words on screen and the safe area
On a 1080 x 1920 reel the app covers the edges. The pack's numbers: keep words below y 230 and above y 1440, and keep the right 230 px clear (like, comment and share buttons). Stories: between y 250 and y 1600. These are the pack's numbers, not Instagram's own, so look at one draft in the app's preview on a phone before trusting them.

Our story videos have drawn captions near y 1480, a little under that line. Check the next draft against the caption and buttons on a real phone.

Six words or fewer per card. Burned-in captions for the whole video, since most first views are muted (we already do this).

## 5. The Instagram caption
Derek's caption rule (2026-12-22, `short-video-format.md`, Captions) stays as it is. On Instagram, also:
- **The feed shows about the first 125 characters,** then "... more". "Clean a Cat on Roblox: " uses 23 of them, so the hook after it has about 100. It must end whole inside the window, never mid word.
- **Five tags at most.** Instagram capped tags at five per post in December 2025 (press reports, for example Social Media Today, 2025-12-19). `#cleanacat` first, then up to four that name the topic. Never `#viral`, `#fyp`, `#explorepage`: they name nothing.
- **Search reads the caption text.** The search words go in as plain words in a normal sentence ("cat washing game on Roblox"), not only as tags.
- **A link in a caption cannot be tapped.** Keep the line Derek asked for, and make sure "search Clean a Cat on Roblox" is there too.
- **One ask.** A question a kid can answer ("Which cat would you wash first?"). Never "comment X and I will message you" (young audience rule).
- **A reel's caption is not a second hook.** The video carries the hook. The caption carries the name, the ask and the search words.
- Few emojis, none as the first character. Run skill `unslop` last, as for all copy.

## 6. Reading results
Add these to the results table when the app or Buffer shows them. Raw views say the least.

| Number | How | What it tells |
|---|---|---|
| Times our usual | views / our own middle (median) views on that app | A real hit (3 or more) or a normal day (under 1.5). Same idea as `similar-content-study.md` |
| Hold at 3 s | viewers still there at 3 s / viewers who started | The hook's grade |
| Sends per reach | shares / reach | The strongest sign a video travels |
| Non-follower reach | share of reach from people who do not follow | Whether it left our own followers at all |
| Follows per reach | follows / reach | Whether the profile turned a view into a follow |

How to read them:
- Top five beside bottom five. If hold at 3 s differs, it is the hook and nothing else.
- **Views and no follows is a profile problem, not a video problem** (section 7). No views is a hook problem.
- Check day and hour last. It is almost never the cause.
- Say how many posts the read stands on. Under about 30 posts it is a hint, not a finding.
- Keep a log line per post: date, app, hook shape, first line. Without it nobody can tell which shape won.

Looking at other accounts is `similar-content-study.md`. Two things the pack adds: pick accounts within about 10 times our own size, since a format can work only because the account is huge, and read by hand the hooks that fit no shape, since a new shape hides there.

## 7. The profile (Derek changes the fields)
A viewer comes from one reel and decides in about 3 seconds. For a list to hand Derek, check:
- **Name field** (30 characters, the bold line, read by search): the game name plus searched words, for example "Clean a Cat | Roblox game".
- **Bio line one:** what you do in the game, for a kid, in plain words. Then the one link.
- **Three pinned posts:** the best video, the clearest "what is this game" video and the newest update.
- **One link,** to the game page.
- **Covers:** each reel's cover is picked, not left as frame one, with about four big words.

## 8. Other moves, kept for later
- **Answer a comment with a reel.** A question many viewers ask becomes the next video, with the hook already written. Fits kids.
- **A picture carousel** (1080 x 1350, 6 to 10 slides, cover of six words or fewer, one idea per slide, a recap slide people screenshot) suits update notes or "every cat in the Index". The second slide must stand alone, since the app can show it first.
- **One long video gives four to six posts:** pull out each moment that stands alone and give each its own hook shape. The page video takes are a source.
- **Reel styles to test** against our 3D story videos (from `../transcripts/2026-12-23/jayantcreates-five-reel-styles-notes.md`): moving words only, a short launch film for an update, a plain explainer of one feature. Three of a style before judging it.

## 9. Not for us
- Direct message funnels, keyword comments and follow-up messages: the audience is young.
- Commenting on other accounts as the game, and replies under our posts: only Derek, by hand, if he wants to.
- Any tool that posts, comments, follows or messages by driving the site: against Instagram's terms and it gets accounts blocked. Posts go out through Buffer on Derek's say (`buffer-posting.md`).
- Made up numbers, players or results. A missing number is asked for, never invented.
- The pack's scripts (hook scorer, beat timer, caption checker, humanizer): not copied. Sections 1, 3 and 5 are their checks by hand, and `unslop` covers the humanizer. Copying them in is a `tools` issue if hand checks prove slow.
