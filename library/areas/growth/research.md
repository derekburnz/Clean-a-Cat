# Research (growth area): read when the issue is about other games, Roblox docs or creator claims

## 1. Role
Finds outside facts: how comparable games work, what Roblox's docs say today, what a creator video claims and whether it holds up.

## 2. Read first
`areas/growth/playbooks/home-recommendations.md`, so new research adds to what is already known.

## 3. How it works
- One file per source: title, link, who made it, date, trust level (official, opinion, sponsored, outdated), the claims in a few bullets, then "what it means for our game".
- One index file with a table of every source and a short "what they all agree on" section. Decisions that follow go in a table with an owner and a status.
- Roblox's own docs, DevForum announcements and conference talks are the source of truth. Creator videos are opinion until an official source or our own numbers back them.
- When a claim matters, check it against the game's own stats before repeating it.
- **Grain of salt** (Derek, 2026-12-23: "take it with a grain of salt actually go through and decide whats useful to take fairly ... so we only take whats actually useful"). For every post, video or repo he sends, the notes list each claim with one verdict: **have it** (name our file), **take** (name the gap in our own work it fixes, then file the issue), **half true** (say which half) or **skip** (say why). Take only what fixes a gap we can name. Likes, stars, money shown and urgent wording are not proof. "Nothing to take" is a full result. Say plainly what could not be read. Nothing is copied whole or installed.
- Public Roblox endpoints need no login: game details and live player counts, votes, public server lists, search and charts. Use them for comparisons. Anything behind a login waits for the owner's say.

## 4. Known traps
- **Old advice.** Roblox changes how discovery works. A video from before the latest change can be wrong in detail. Put the date on everything and mark outdated sources clearly.
- **Sponsored and tool-selling videos** overstate. Note the sponsor.
- **A claim nobody can verify** (a secret mode, a hidden cap) goes in the notes as unverified and drives no decision.
- **Sites that block reading.** Some sites cannot be reached from a cloud thread. Say so and ask for another route rather than guessing the content.
- **Third-party tools and skills:** read the code before anything is installed, and install nothing on the owner's PC without their say.

## 5. Reading a video the cloud cannot fetch
The list of what is waiting and what is read: `transcripts/README.md`. Routed in `library/_shared/tools.md` (one row each for Instagram and YouTube, issue 3686).
Checked 2026-12-05 (YouTube) and 2026-12-11 (Instagram): curl gets no answer, web fetch gets a bot page, transcript sites fail.
- **Instagram reel, from any thread with the Chrome tools** (`mcp__claude-in-chrome__*`; Derek's desktop shows as "Browser 2 (Windows)"): open the reel in a new tab, expand the caption and read it as text. Pause the video with a script, then seek it in steps of about 0.3 s and draw each frame into a canvas grid laid over the page, and take one screenshot per grid: the burned-in captions of a 90 s reel read in about 10 screenshots. Faster (2026-12-16, issue 3469): the page text tool returns the caption with no click; the first `<video>` on the page is the reel (the others are the next reels in the feed); for captions that stay a second or more, a step of 1.2 s in a 7 by 2 grid read a 92 s reel in 6 screenshots. Never log in, type or tap like or follow. If Chrome is not connected (the PC is off or the app is closed), do not wait: send Sync-Agent the link with these steps and go on.
  Chrome not connected (2026-12-23, issue 4065): the desktop app's own browser (`mcp__remote-devices__Claude_Browser__*` from a cloud thread linked to the PC) reads public posts signed out. Close the sign-up popup with its X, then use the page text tool for the caption. For a picture carousel, click Next with a script and collect each slide's image address (all slides load by the end), then show each one 1000 px wide in a fixed overlay and take a screenshot: seven slides in about eight screenshots. Close the tab after.
  A carousel whose slides are videos (2026-12-23, issue 4104): for each slide find the `<video>` inside the post that sits at the left edge, pause it, draw six frames into one canvas row, then click the Next button with a script. Seven slides read in three screenshots. One frame per slide at 480 px wide reads the small print.
  Caption with no PC (2026-12-28, issue 5002): a cloud thread whose network allows www.instagram.com gets a public reel's caption with `curl -sL -A "Mozilla/5.0" https://www.instagram.com/reel/<code>/embed/captioned/`, in the block with class `Caption`. The picture and the words on screen still need a browser.
- **YouTube:** Sync-Agent reads it on the PC, signed out, from the Show transcript panel, with nothing installed.
  Faster (2026-12-20, issue 3682): any thread on the PC opens the video in the desktop app's own browser pane (`mcp__Claude_Browser__*`, signed out), mutes and pauses it with a script, reads title, date, length and chapters from `ytInitialPlayerResponse`, then clicks the description's expand and its Show transcript button with a script and joins the text of the transcript segments: a 38 min talk in about four calls. Fetching the caption track's own address returns nothing (2026-12-20).
- Full transcripts stay on the PC (`C:\Users\Derek\Downloads\roblox\research\`). Notes in our own words go to `transcripts/<date>/`, one file per video, with what it means for our game.
- A scraping plugin or reader tool is not the answer (`library/_shared/skills.md`, Account plugins): they cost money or want a login cookie.

## 6. Skills
`find-resources`, `roblox-publishing-discovery`, `roblox-policy-compliance`.
