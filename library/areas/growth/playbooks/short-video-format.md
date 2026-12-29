# Playbook: short video format

Rules for TikTok, Reels and Shorts videos about the game, and for the game page video. They come from studying short videos that spread, from a scripting method (write for one viewer, each line sells the next) and from the owner's notes on the first story videos. Copy the format of videos that work, never their art, music or words.

The reasons behind these rules, from a study of videos that spread, are in `reels-study.md` beside this file. Checks to run on a hook, a script and an Instagram caption before a draft goes to Derek are in `instagram-posts.md`. Checks on the finished cut, its cover and its export are in `video-edit-checks.md`.

## What videos that spread all do
1. **The payoff is on screen in the first second.** No greeting, no logo card, no slow establishing shot.
2. **One idea per beat, about 3 to 5 seconds each, with a visible counter** ("2/5"), so the viewer always knows how far along they are.
3. **Big subtitles, word by word, in the middle of the frame,** bold, with the key word coloured. Every line has a picture. The video works on mute.
4. **A narrator character in the corner,** the same one every time. It builds recognition without anyone showing their face.
5. **Short:** aim for 25 to 40 seconds. Cut anything with no visual change in the next 3 seconds.
6. **An ending that asks for something small.** A question gets more comments than "follow us".

## The story format
The format that worked best for a game: a short narrated story about one player, in the style of a current trend.
- **Open with the trend's line,** spoken over the most striking shot. Check what the trend's opener is right now and match its wording and voice style.
- **Script rules:** write for one viewer (for example a 9 to 14 year old who likes rare things and showing off). Line 1 opens a question with a specific object or number. The first payoff lands by about 8 seconds. Open a second question at 60 to 70% of the way through. Lines under 9 words, about one cut per line. Answer the one objection the video raises in a single line.
- **Honest odds and money:** odds appear only as the real in-game number. Never "first try", never "free", never a Robux price.
- **The end card is the game icon plus a join line, and nothing else.** No gameplay clip tacked on the end: the viewer goes to the page to see more.
- **Every shot shows something happening** and reads on a phone. No sky-only shots, no dark scenes, no character standing still. A character must never clip through the scenery.

## Narrator and world
- **One cute narrator** in every video, original to the game, with simple faces that change with the line: bored or flat on a dull line, a gasp on a surprise, ^ ^ with a big open smile on a win. No blush, no staring goggle eyes.
- **The world sets the tone.** Bright deep-blue sky, clouds, a busy town or the game's own map, a few people standing about. Grey skies and empty flat ground look unfinished next to the trend videos.
- **Film in the game's own maps** as soon as there are any. It sells the game and it looks better than anything built for the video.

## Scripts save model time
Write each repeated job as a script once and run it, rather than having an agent redo the steps by hand each time (this is the point of the "engine" videos that go around). The story kit already does this: a new video is a `script.txt` plus a `shots.py`, then one `engine/run.sh` command. Spend the model's time on the script and the shots, not on running ffmpeg. For each new kind of video, list its steps and mark which still need a model (the story, the hook, a look at a still); every other step gets a script the first time it is done twice. Still by hand on 2026-12-23: the caption check, Buffer scheduling and the results read (`../transcripts/2026-12-23/oogwaybusiness-python-engine-notes.md`).

## Layout (1080 x 1920, 30 fps)
- The video fills the screen.
- The headline sits over the top on a soft dark fade.
- The caption sits in the lower middle.
- The narrator is a small overlay in a bottom corner, not half the screen.
- Hide the game's side menus before recording, and crop the HUD out of gameplay shots.
- Keep words clear of where the app draws its own caption and buttons: the top, the bottom quarter and the right edge. Pixel numbers and the check on a phone: `instagram-posts.md` section 4.

## Captions
No long descriptions. A caption is:
1. The game's name with "on Roblox".
2. The link.
3. Three to five plain search words (also put them in the alt text). Plain words now do more than hashtags.
4. Tags, as many as each app allows without penalty. Check each app's current limit; going over can void them all. Instagram allows five since December 2025.

Derek, 2026-12-22: "make sure to make game name obvious in descriptions of videos". Every caption opens "Clean a Cat on Roblox: " and the hook, then "Game name: Clean a Cat", the link, the search words and the tags with `#cleanacat` first. A YouTube title opens with the name too. What Instagram adds (the 125 character window, one ask): `instagram-posts.md` section 5.

## Testing hooks
- **Trial reels:** where an app offers it, post two or three versions of the same video with different openers to non-followers first, and put only the winner on the main page. Claude picks the winner (since 2026-12-29).
- Try each tone (cozy, funny, rare pull) at least three times before judging it.
- Read results a few days after posting: views, likes, comments and follows per platform, in one table.

## Comment asks
- A comment question that fits kids ("Which one would you pick first?") is fine.
- "Comment X and I will send you the link" is allowed since 2026-12-23 (Derek: "our players are actually not usually young", issue 4108). How to do it fairly, and who sends the message: `instagram-posts.md` section 8.
- No player names on screen.

## Voice
- A free local text-to-speech voice is fine as the default. Pick one voice and keep it for every line and every video.
- The "In this world" and "In this town" trend narrator: no creator has said which voice it is. The guides that name one say ElevenLabs Adam, read at a normal pace and then played about 1.3 times faster like a tape, so pitch and pace rise together (checked 2026-12-23, [trend voice notes](../trend-voice-2026-12-23.md)). Our free way to that sound is `videos/engine/voice6.py`: Kokoro `am_adam` with misaki phonemes, raised 3 semitones by playback rate alone, pace 1.17, one gain, no compressor on the voice (Derek picked it by ear on 2026-12-23: "number 2 adam clean for voice"). The older match (Kokoro `am_adam` up 4 semitones with a wobble, `story-kit/src/kokoro_voice.py`) is what Derek heard as "a little reverbed and not proper english". Never clone a real person's voice.
- Put half a second before the first word (the story kit's assemble step does it), or the opening line is lost as the video starts.
- The voice sits clearly over the music: the assemble step compresses it to about -11 LUFS overall.
- A paid voice needs the owner's OK, and its plan must allow commercial use. Free tiers often do not.
- Voice over real pictures beats plain footage with music.

## Music and sound
Only the game's own music or music licensed for use off Roblox. Music from Roblox's Creator Store is licensed for use inside Roblox only.

## Which cat
Derek, 2026-12-23: "start using some of the cooler cats for stories like the fire one". Then, on the draft that used the fire cat: "i meant use cool cats similar to the ember story... not use ember" and "just stop using pink and rainbow ones over and over". So a story gets a striking cat that no recent video starred (Comet, Thunder, Glacier, Galaxy and others like them), never the pink or Rainbow cat again. A cat he names is an example of the look, not the pick. Show it as the game has it, with no shapes added. The log in `../videos/README.md` shows which cats were used.

## The game page video
Different rules, because it sits on the store page:
- Real gameplay only.
- No on-screen text.
- Smooth takes (see `areas/motion-fx/video-tools/recording-tips.md`).
- The test character is not the focus, and no clutter in frame (pop-ups, tips, other players' names).
- The best moment in the first 3 seconds. About 20 seconds, 1920 x 1080.
- The owner uploads it.

## How we watched other people's videos
Some sites block cloud threads. What works: the owner's signed-in browser, with the owner's say, opening the video and sampling frames at a few timestamps to read the hook, the on-screen text, the pacing and the ending. Never log in and never type anything. Third-party tools that promise to do this are read before they are installed, and most need a login cookie that must not be handed over.

## Voices (Derek, 2026-11-24)
**The story voice since 2026-12-23** is "adam clean" (Derek: "number 2 adam clean for voice"), for every story video: `voice6.py --voice am_adam --semis 3 --pace 1.17`, mixed with `mix6.py`. Steps: [the engine](../videos/engine/README.md). The rest of this section is older.

Make voice overs with the voice studio repo, github.com/debpalash/voicestudio (Derek confirmed 2026-11-24), not ElevenLabs. Do not buy or sign up for ElevenLabs.
What the repo page says (read from the public page, partly a summary, not tested by us): a local app for voice cloning, voice design, dubbing and narration in many languages; the free app needs no account or paid key; it runs on CPU (slower) or GPU; it also lists a CLI, a local API and a Docker image (port 3900, API key). The app code is AGPL-3.0 and each voice model has its own license, so check a model's license before using its voice in a public video. A Pro build and a Cloud plan are paid; we use neither.
Not yet checked: whether it runs from a cloud thread, which models to pick and their download sizes. Its installer is a pipe-to-shell command, so do not run it blind: read the script first, and try it on a throwaway cloud box or Sync-Agent's PC only with Derek's OK. Until then story-kit's `src/kokoro_voice.py` and `src/revoice.py` stay as they are. Any real person's voice needs their OK, and who decides what goes out is in `buffer-posting.md`.

## Our own results (2026-12-08, `../past-work/niche-video-study-2026-12-08.md`)
- Story videos did best on TikTok, mechanic hooks ("the blanket that brings you cats") on Instagram, and teasers and plain rarity shots lost everywhere. YouTube views are flat, so judge a video on TikTok and Instagram.
- Comments are near zero, so the end question needs to be on the cover or first frame too, and a series number helps.
