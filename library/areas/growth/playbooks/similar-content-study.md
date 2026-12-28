# Playbook: similar content study

How to check a large batch of other people's short videos like ours and find what the ones that blow up do differently. It is the method from a reel Derek sent on 2026-12-22 (a game dev whose reels all stopped near 2,000 views checked 987 shorts from 33 channels; notes in `../transcripts/2026-12-23/deathsteelgame-987-shorts-notes.md`, issue 4087). The first run on content like ours is `../similar-content-study-2026-12-23.md`.

How it differs from the playbooks beside it: `competitor-ad-breakdown.md` reads about fifteen ads closely by hand before an ad round. This one counts about a thousand posts by script, scores each against its own channel, and only then looks closely at the few that stand out. `reels-study.md` and `short-video-format.md` hold the format rules its results feed.

Copy the format of videos that work, never their art, characters, names, music or words (original IP). Nothing here posts, likes, follows, logs in or installs anything.

## The idea in one line
A view count means nothing by itself, because a big channel gets big numbers for anything. So score every short as **views divided by its own channel's usual views**. A short at 3 times its channel's usual "took off". Then ask what the ones that took off share that the rest do not.

## When to run it
- Before a new round of social videos, or when our own videos sit at the same view count post after post.
- Not more than once every two months: the formats move slowly, and one run is about an hour of thread time.
- One run is one issue (growth) and one file.

## Step 1: write our own number and the question first
At the top of the file, before looking at anything: our usual views per post on each app (from Buffer), and the one thing the run must decide, for example "what goes in the first second of the next five videos". The reel's creator started from "my reels all die at 2,000 views".

## Step 2: pick the channels
About 30 channels in three or four groups that share something with our videos: the same subject (cats, pets), the same action (washing, grooming, cleaning), and the same kind of account (Roblox games and developers posting their own shorts). Find them with the channel filter of YouTube search and by looking up who posted the top shorts for a few plain searches. Keep a channel only if it has 10 shorts or more and its usual views are over 100; below that the score is noise. Include our own channel as a row, but never in the counts.

## Step 3: collect the shorts by script
YouTube Shorts is the app to count on, because a channel's Shorts page gives every short's title and view count to a signed out browser. A cloud thread cannot fetch YouTube; a thread linked to Derek's PC can, through the desktop app's own browser pane, signed out (`../research.md` section 5).

1. Open any YouTube page in the pane. From then on, fetch pages from inside it with a script (same site, no login).
2. For each channel fetch `/@handle/shorts` and read `ytInitialData` out of the page text. Every `shortsLockupViewModel` is one short: its id, its title, and its views at the end of `accessibilityText` ("9.1 thousand views"). The first page holds the newest 48, which is enough.
3. The first frame of every short is a picture at `i.ytimg.com/vi/<id>/frame0.jpg`. No video has to be played to see it.
4. For length, date and caption, fetch `/shorts/<id>` and read `ytInitialPlayerResponse` (`videoDetails.lengthSeconds`, `microformat...publishDate`, `shortDescription`). About one a second; run it as a background job in the page and poll, because a script call times out after 45 seconds.
5. Keep everything in the page's memory and send back only counts and short lists. A thousand titles sent whole fill a thread for nothing.

Traps met on the first run: the view count is not in `overlayMetadata` (it reads as zero); search fetches fail now and then, so retry; a new tab is needed for anything that plays video, because loading another page wipes the collected data. The per short pages are the limit: fetched without the pane's cookies, YouTube asked for a sign in after about 350; fetched with them (a plain `fetch`, still signed out), about 500 more came before it stopped again. So fetch the channel pages for every channel first, then the per short pages slowly, and never sign in to get past it: a run with lengths for most shorts is enough.

Instagram and TikTok show view counts on a profile's grid too (the reel's creator's own profile was read that way), but one page at a time. Use them to spot check a finding, not to count.

**The official way to count Instagram (found 2026-12-28, issue 5007, not set up).** Meta's Business Discovery lookup gives the public posts of any Business or Creator account by name, with `view_count`, `like_count` and `comments_count` ([Meta's page](https://developers.facebook.com/docs/instagram-platform/instagram-api-with-facebook-login/business-discovery)). It would let steps 4 to 7 run on reels by script, with no scraping and no login by a tool. What to know first:
- It needs our Instagram to be a professional account linked to a Facebook Page, a free Meta app and an access token. The app and the token are Derek's to make, and the token never goes in the repo or chat. Do not ask him for it: YouTube answers the same question today.
- Private, personal and age-gated accounts do not come back. `view_count` counts paid views too, so a boosted reel looks like a hit.
- This cloud network refuses `graph.facebook.com`, so it would run on the PC.

## Step 4: score every short
- **Usual** is the channel's median views over the shorts collected, not the average: one hit drags an average up.
- **Multiple** is views divided by usual. **Took off** is 3 times or more (the reel's line). **Died** is a third or less.
- Leave out shorts under a week old where the date is known: they are still growing.
- Where dates are known, score only shorts from the last 180 days: older ones are another era of the channel. Leave out paid posts (`#ad`, "paid partnership"): their views were bought.
- A kind of video that took off twice or more on one channel, or on two channels, is a recipe and goes first. A lone hit may be luck; keep it only when its opener clearly made it.
- Never compare a multiple on one app with a multiple on another. Each short is scored against its own channel on its own app; TikTok multiples run far higher than Instagram's.
- Write down the base rate: what share of all shorts took off. The reel found about 13%. Every later number is read against this.

## Step 5: read the pairs
Find shorts on the same channel with nearly the same title where one took off and one died. Whatever differs between them is not the title. Look at their first frames side by side, then at their first seconds: open each at `/shorts/<id>` in a second tab, mute and pause it with a script, seek to about ten moments in the first 12 seconds and draw them into one strip. Keep each strip in the tab's `sessionStorage` as a picture, then lay four strips on one screen for one screenshot (a hidden `/embed/` frame did not load the video). Pairs are the strongest evidence in the whole run, so take six or more.

## Step 6: count what the winners share
Lay the first frames of the biggest winners in one row and the worst losers under them (at most two per channel, so one channel does not decide it). Count, for each row:
- Is one main subject big and in the middle?
- Is something already happening (hands on the animal, a tool on the dirt), or is it a still pose, a wide shot, a menu, a logo?
- Can a stranger tell what the video is in half a second?
- Is there a short line of text, and what does it say: the stake ("First bath in 4 years"), or news and asks ("update", "follow")?
The reel's result to check against: 13 of 16 winners put the main character front and centre.

## Step 7: test one kind of opener against the base rate
Pick a pattern, mark every short that has it, and compare its took off rate with the base rate. The reel's test: shorts that open with news or an ask, 5% against 13%. Tests worth running each time: news or ask, a question, how to, a number, a "Day N" series, conflict words (angry, versus), before and after. Give the count beside every percentage and say when it is too few to trust (under about 30).

Then the same for length, by bands (under 15 s, 15 to 30, 30 to 45, 45 to 60, over 60), and for posting rhythm (posts per week of the channels with the most hits against the rest).

## Step 8: what we never take
The list in `competitor-ad-breakdown.md` step 6 applies whole: nothing that is not in the game, no "free", no countdown pressure, no direct message bait, no scary or mean hooks, nobody else's character or sound. Add one from this method: a hook built on an animal's fear or anger. It is the biggest winner in the pet groups and we do not use it; our cats are muddy, never scared.

## Step 9: the changes
Three to five changes for our next videos, each one line and the number behind it. Each must show a real action from the game's first minutes, work on mute, and break nothing in step 8. Write down first what will count as a win for each (our own multiple: a post at 3 times our usual). Then make one video differently and read it, as the creator did. The owner approves every post.

## Where it goes
- The run: `library/areas/growth/similar-content-study-<date>.md`, with the question, the channel table, the base rate, the pairs, the counts, the tests, "seen, not taken" and the changes. Public counts only; our own Buffer numbers beyond a rounded usual stay in the shared folder.
- A change worth doing becomes its own issue through the coordinator.
- A lesson that holds across runs moves into `reels-study.md`.

## Known limits
- Views are all an outsider sees: no watch time, no skip rate, no shares. A multiple shows that something spread, never why. Every "why" is JUDGMENT.
- A view count is rounded on the channel page ("1.2M"), which is fine for a multiple.
- The newest 48 shorts of a channel are a slice in time. A channel that changed format halfway has two usuals.
- Sound cannot be heard through a paused frame. Read it from the caption, the sound label and burned-in subtitles, or mark it not checked.
- Some channels in the pet and cleaning groups repost other people's clips or make them with AI. Their counts still show what viewers stop for, but mark them, and never treat their way of working as one to copy.
