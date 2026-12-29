# Our social videos: scripts, post text and where each went

One folder per video, in the shape of [video-edit-checks](../playbooks/video-edit-checks.md) section 7, so nothing is made twice and anyone can tell where a video went. Moved here from the shared folder on 2026-12-23 (issue 4116).

Each folder holds:
- `script.md`: the words, with the hook shape named and the first line;
- `post.md`: the post text, one heading per app;
- `where.md`: one line per app with date, time and the link once live;
- the scene source the engine films (`.js`), and for a voiced video its voice lines (`.txt`) and timings (`.json`).

The page, shoot, voice and mix scripts are in [engine/](engine/README.md), once for every video.

## The log, one line per script
Add a line when a script is written, before it is filmed. Search this table before writing a new script.

| Date | Video | Hook shape | First line | State on 2026-12-29 |
|---|---|---|---|---|
| 2026-12-22 | [wash-the-muddy-cat](wash-the-muddy-cat/script.md) | Before and after | Can we get this cat clean? | Not used (first round, replaced by the three stories below) |
| 2026-12-22 | [which-cat-first](which-cat-first/script.md) | Head to head | Which cat do you wash first? | Not used (first round, replaced by the three stories below) |
| 2026-12-22 | [christmas-box](christmas-box/script.md) | The reveal | Who is hiding in the box? | Not used (first round, replaced by the three stories below) |
| 2026-12-22 | [the-muddiest-cat](the-muddiest-cat/script.md) | The biggest | The muddiest cat in town walked into my spa, and everybody ran away! | Posted 2026-12-22 |
| 2026-12-22 | [ember-hates-baths](ember-hates-baths/script.md) | The biggest | This cat got kicked out of every bath in town! | Posted 2026-12-23 |
| 2026-12-22 | [the-present-that-sneezed](the-present-that-sneezed/script.md) | Cold open | Somebody left a present outside my spa, and it sneezed! | Posted 2026-12-24 |
| 2026-12-23 | [four-years-no-bath](four-years-no-bath/script.md) | Before and after | This cat has not had a bath in four years. | Posted 2026-12-23, YouTube 2026-12-26 |
| 2026-12-23 | [guess-the-word](guess-the-word/script.md) | A guess, with before and after under it | Guess the word under this mud. | Not used (Derek: "mid") |
| 2026-12-23 | [pink-cat-close-up](pink-cat-close-up/script.md) | Before and after, finished cat first | pov: you found the cat washing game on Roblox | Posted 2026-12-26, YouTube 2026-12-27 |
| 2026-12-23 | [ember-heater](ember-heater/script.md) | Cold open, with a reveal | My whole spa froze. | Posted 2026-12-28, not on YouTube |
| 2026-12-23 | [comet-space-cat](comet-space-cat/script.md) | Cold open, with a reveal | A star just fell through my roof! | Posted 2026-12-29, not on YouTube |
| 2026-12-29 | [storm-cat](storm-cat/script.md) | Cold open, with a reveal in the middle | Do not touch this muddy cat! | Queued in Buffer, 2026-12-31, not on YouTube |
| 2026-12-29 | [five-baths](five-baths/script.md) | A count (5 baths in 1 day), with a reveal | I washed this cat five times today. | Queued in Buffer, 2027-01-02, not on YouTube |
| 2026-12-29 | [jade-statue](jade-statue/script.md) | Cold open, with a reveal in the middle | My garden statue just ate my sandwich! | Queued in Buffer, 2027-01-04, not on YouTube |
| 2026-12-29 | [pharaoh-cat](pharaoh-cat/script.md) | Cold open, with a reveal in the middle | I dug up a cat in my garden! | Queued in Buffer, 2027-01-06, not on YouTube |
| 2026-12-29 | [genie-cat](genie-cat/script.md) | Cold open, with three wishes that go wrong | This dusty cat came out of a lamp! | Queued in Buffer, 2027-01-08, not on YouTube |
| 2026-12-29 | [wind-up-cat](wind-up-cat/script.md) | Cold open, with a reveal in the middle | I found this rusty cat in the trash! | Queued in Buffer, 2027-01-10, not on YouTube |

The hook shapes of the eight December videos were named during the move, from the table in [instagram-posts](../playbooks/instagram-posts.md) section 2; only `guess-the-word` had its shape written down when it was made. Two share the opening idea of the dirtiest cat (`the-muddiest-cat`, `four-years-no-bath`): pick another for the next one.

On the December results, read in Buffer on 2026-12-29: on Instagram the videos that open on a very dirty cat did best, and YouTube is flat. So the next three open on a dirty cat, wash it clean and then add a twist.

## What Derek turned down
Read this before writing a script, and add a line the day he says no to a video or asks for a change (issue 5007). Why: his notes sat in several places, so a new script could repeat one. A standing rule still goes on its preferences page too.

| Date | Video | What he said | So |
|---|---|---|---|
| 2026-12-23 | guess-the-word | "this one is mid" | No guessing game over a muddy cat |
| 2026-12-23 | pink-cat-close-up, round 1 | "the fluffy model looks weird fix" | The cat as the game has it, nothing added |
| 2026-12-23 | ember-heater | "i meant use cool cats similar to the ember story... not use ember" | A cat he names is an example of the look, not the pick |
| 2026-12-23 | ember-heater | "just stop using pink and rainbow ones over and over" | A striking cat no recent video starred |
| 2026-12-23 | stories with the older voice | "a little reverbed and not proper english" | `voice6.py` with its default voice |

## What is not here
- The video files, the models (`.glb`, `.fbx`) and the frame sheets stay in the shared folder, `work/3870-simple-videos/` (rounds 1 to 4, `test-1`, `words-1`, `close-up-1`), newer ones in `work/<issue>-<name>/`. The repo is public and holds text; big files follow [media](../../../_shared/media.md).
- Earlier rounds of a story (older voices, older scenes) stay in the shared folder too. The repo keeps the last version of each.
- Views and other numbers of our own posts: read them in Buffer.

## A new video
1. Copy the newest folder of the same kind, rename it to the video's slug and add its line to the log.
2. Write `script.md` first, with its hook shape, and run the hook check of [instagram-posts](../playbooks/instagram-posts.md) section 1.
3. Film it with the engine, check it with [video-edit-checks](../playbooks/video-edit-checks.md), and put the mp4 in the shared folder under the issue's work folder.
4. Check that the voice is "adam clean" before you film: `voice6.py` run from this repo has it as its default, an older copy may not.
5. Write `post.md`, then fill `where.md` when it is queued and again when it is live.

Back to the [growth guide](../CONTEXT.md)
