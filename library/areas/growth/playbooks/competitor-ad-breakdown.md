# Playbook: competitor ad breakdown

How to break down the short video ads and posts of games like ours, by hand, and turn what they share into briefs for our own page video, posts and ad pictures. Run it when the owner is about to start ads or a new video round, not before: ads go stale in weeks, so a breakdown done early is out of date when it is needed. It came from a reel about a "competitor ad spy" tool (issues 3256 and 3268); we keep the method and skip the tool.

Copy the format of ads that work, never their art, characters, names, music or words (original IP). `reels-study.md` and `short-video-format.md` hold the format rules this feeds; `ads-basics.md` covers the Roblox sponsored tiles themselves.

## When to run it
- The owner says ads or a paid video push start within about two weeks.
- Before a new page video or a new batch of posts, when the last breakdown is over two months old.
- One run is one issue (growth) and one file. Do not keep it running in the background.

## Step 1: write the question first
One line at the top of the file, before looking at anything: what the breakdown must decide. For example "which first two seconds do we test for the page video" or "which three ad pictures does the model thread make". A breakdown with no question turns into a list nobody uses.

## Step 2: pick the games
Five to eight Roblox games a player of ours would also play: same subject (cats, pets), same verb (cleaning, caring), or same feel (cozy tycoon). Take them from the benchmark sheet and `research.md`. Add one or two outside the niche that are growing fast right now, to see what the current format is. Note each game's player count band and the date beside it, from the public Roblox endpoints.

## Step 3: find the ads
A cloud thread cannot read most of these. The reading runs on the PC through Sync-Agent, signed out, with the method in `reels-study.md` (pause, step through frames, read the burned-in text). Never log in, never hand a login cookie to a tool and install no scraper: the "ad spy" tools that promise this need a cookie or an account, and the pages below show the same ads for nothing.

| Where | What it shows | Notes |
|---|---|---|
| Meta Ad Library (public page) | Every ad an advertiser runs now on Facebook and Instagram, with its start date | Search the game or studio name. An ad that has run for months is one they kept paying for |
| TikTok Creative Center, Top Ads | Well performing TikTok ads by country, industry and time range | Filter to games. Some detail needs an account; use only what shows signed out |
| The game's own TikTok, Shorts and Reels pages | Their posts, most viewed first where the app allows | Not ads, but the same format question, and most small Roblox games only post |
| Roblox Home and Search | Sponsored tiles (a picture and a name) | Seen only by chance on the owner's own Home. Note what he sends, do not hunt |

Most Roblox games of our size run no video ads off Roblox. When a game has none, break down its three most viewed posts instead and mark the row "post". Say in the file how many rows are ads and how many are posts.

## Step 4: one row per ad
Aim for fifteen rows or more across the games; fewer is a direction, not a pattern.

| Column | What to write |
|---|---|
| Game, where, link, date seen | So a later reader can find it |
| Ad or post | Which one it is |
| First 2 seconds | Exactly what is on screen and any words, in our own words. This is the hook |
| Hook kind | One of: before and after, big number, rare thing, funny fail, question, cute close-up, trend line, other |
| Format | Plain gameplay, gameplay with voice or captions, a person talking, story, meme edit, cartoon |
| Length | Seconds |
| What the player sees | Which real part of the game, and whether it is something a new player reaches in the first minutes |
| Call to action | The last screen and the caption ask |
| How long it has run | From the start date where shown; for a post, views against that page's usual views |
| Honest | Yes or no: does the game really play like the ad shows |

Mark every row SEEN (we watched it) and the date. A claim about why an ad works is JUDGMENT unless the page shows a number.

## Step 5: find what repeats
- Count each hook kind and each format. A pattern is the same thing in at least three games.
- Weigh long running ads above new ones, and posts far above a page's usual views above ordinary ones. Nobody outside can see spend or results, so staying power is the only signal; say so in the file.
- List separately what the top two or three games do that the rest do not.

## Step 6: what we never take
Leave these out of the picks even when they repeat, and list them once under "seen, not taken":
- Anything that is not in the game: fake gameplay, a rarity a new player cannot reach, "first try" pulls.
- The word "free", Robux prices or giveaways, countdown pressure, "last chance".
- Follow gates, and any ask that holds the promised thing back until the viewer does more. A plain "comment a word and I will send it" may be taken since 2026-12-23 (Derek: players are usually not young; `instagram-posts.md` section 8).
- Another game's character, name, sound or look, a real person's face, or a trend sound we have no right to use.
- Scary, sad or mean hooks. Our players are young; a hook must be kind and must make sense from the picture alone.
- Odds shown as anything but the real in-game number.

## Step 7: the picks
Three to five picks, each one line plus a reason: a hook to test, a format, a length, an ending. Each pick names what it changes: the page video, a post, or an ad picture brief for the model thread. Each pick must pass the three checks: it shows a real action from our first minutes, it works on mute, and it breaks nothing in step 6.

Before any pick is tested, write down what would count as a win (for a post: views and watch time against our usual; for an ad picture: tap rate and minutes per play, see `ads-basics.md`). Hooks are tried one after another or as trial reels. No A/B or split tests inside the game.

## Where it goes
- The file: `docs/growth/competitor-ads-<year>-<month>.md`, with the question, the game list, the table, the counts, the picks and "seen, not taken". Decisions and public facts only: our own spend, results and player numbers stay in the shared folder.
- Each pick worth doing becomes its own issue through the coordinator. The owner decides which run; nothing is posted, uploaded or spent without his say.
- A lesson that holds across runs moves into `reels-study.md` or `ads-basics.md`.

## Known limits
- We see what a competitor shows, never what it earned them. A big studio's ad can run for months while losing money.
- The public ad pages change what they show without a login, and by country. Write what was reachable on the day.
- Ads bring players who behave differently from Home players, and ad players do not count toward Home ranking (`ads-basics.md`). A strong hook that brings players who leave in a minute is a loss.

## Sources
Meta's Ad Library and TikTok's Creative Center help pages (official, checked 2026-12-16 that both exist and are public). Everything about why a format works is JUDGMENT from `reels-study.md` until our own numbers back it.
