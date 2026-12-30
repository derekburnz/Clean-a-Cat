# Playbook: posting through Buffer

Buffer is a scheduling tool that cross-posts one video to several apps (TikTok, Instagram Reels, YouTube Shorts). The owner holds the Buffer login and every social login. This playbook is how a video goes from a file to a scheduled post.

## Who decides
**Since 2026-12-29 Claude plans, checks and schedules the videos itself** (Derek: "go with your recommendations and run the game and social medias yourself"). No OK per video is needed. Before that date Derek approved each one.

A public post cannot be taken back and goes out under Derek's name, so the check moves to us:
- the video passes [video-edit-checks](video-edit-checks.md), every spoken line is read back (`../videos/engine/fin7.py`) and the voice is the one he picked;
- the script goes against nothing in "What Derek turned down" in [the video log](../videos/README.md);
- nothing costs money. A paid plan or an ad is still his call.

## Flow
1. **Issue and script.** File the issue, add the script to the video log, then film.
2. **Check** the finished file as above, then save it in the shared folder under `work/<issue>-<name>/`.
3. **Queue** through the Buffer connector from a cloud thread: `upload_asset` with the file's name and size, `PUT` the file to the address it returns, then `create_post` per app with `customScheduled` and the time with its offset. If the connector is missing, use the owner's signed-in browser. Never type a password or a code.
4. **Read the post back:** the right video (its length), the right caption, the right time in the owner's time zone. To swap a video, upload the new one and call `edit_post` with the new asset on each app's post.
5. **After it posts,** put the links in the video's `where.md` and read the results a few days later.

## YouTube
On 2026-12-29 Buffer's free plan refuses every YouTube post: "Automatic publishing to YouTube is not available on the Free plan right now." Until 2026-12-27 it took one a day. A YouTube post queued before that fails with "would go over this channel's daily posting limit": it is the same refusal, and moving it to another day is refused too. Try once per batch and leave YouTube out while it refuses. Do not pay for a plan. The other way is YouTube Studio in the owner's own browser, when that browser is connected and already signed in.

## Captions per app
Follow the caption rule in `short-video-format.md`: game name, link, three to five plain search words and tags. Each app has its own limits on tags and on links in captions; check them when queuing. Where a link is not allowed, say "search" plus the game's name. A video title can carry a short hook plus the game's name. Instagram: five tags at most, the hook whole inside the first 125 characters, one ask (`instagram-posts.md` section 5).

## Slots
- Pick times when the audience is out of school and awake in the main region. Start with late afternoon on weekdays and late morning on weekends, in the owner's time zone, then follow the results.
- Space posts so each can be read on its own.
- The queue lives in Buffer itself. It does not die when a Claude project is remade, so list what is queued in the handoff notes.

## Swapping a queued post
When a better version of a video is ready, replace the queued one rather than adding a second. Read the queue back afterwards.

With the Buffer connector, use step 4 of the flow. How it worked before that, from a cloud thread driving the owner's Chrome:
1. Push the new file to a branch of a repo the browser can read (a public game repo works), so the Buffer tab can fetch it from `raw.githubusercontent.com`.
2. Open the post's edit (pencil). Hover the video thumbnail and click its X to remove the old video.
3. In the page, fetch the file, wrap it in a `File`, put it on the editor's `input[type=file]` with a `DataTransfer`, and fire a `change` event. This is the same as the owner picking the file.
4. Check the new media URL in the editor: Buffer media ids are MongoDB ObjectIds, so the first 8 hex digits are a Unix time. A new id means the new upload took.
5. Save, and do the same for each app's post.
A site with a strict content policy (Roblox Creator Hub, for example) blocks that fetch. There, open a tab on a site that allows it with a real button click, fetch there, and send the bytes back with `window.opener.postMessage`.

## When a post does not go out
Never post it again straight away, by hand or by a second queue entry, or it may go out twice (issue 5007). First look at the app's own page and at the post's state in Buffer. Only when both show it did not go out, queue it once more, and name the error in the end report. Then fix that app's line in the video's `where.md`.

## Results
A few days after each post, read views, likes, comments and follows per video per app (from each app's page or Buffer's own stats) and append a row to the results table in `areas/growth/Social-Video-Agent/`. Tell the owner in a few lines which story and which app did best.

## Setting up accounts (the owner does this once)
The owner creates the social accounts and connects them to Buffer. Claude can list the steps and suggested defaults (a handle that matches the game, a bio that says what the game is and links to it) and never creates accounts or enters credentials.

## Roblox's own video features
In-platform clips and moments have their own rules, such as limits on voice and music. Read the current rules before making a version for them, and keep the game's own sound only when in doubt.
