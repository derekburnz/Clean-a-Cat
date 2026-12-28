# Playbook: video edit checks (the finished short, its cover and export, measuring someone else's edit)

Hand checks for a short video between "the cut exists" and "Derek sees it", and a way to measure another video's edit with ffmpeg instead of judging it by eye. They come from the video agent skills pack (`../transcripts/2026-12-23/video-agent-skills-notes.md`, issue 4113). The pack is one creator's rules for talking to camera videos (DEV opinion), so each line here is the part that also fits a gameplay or story video. Nothing from the pack is installed.

What a short must do is `short-video-format.md`. The hook, the script timing and the caption are `instagram-posts.md`. This page starts where those stop.

## 1. Look at stills before any full render
A still takes seconds and a render takes minutes. Make one still per beat (the moment the beat is complete), plus the first frame and the last second, lay them on one sheet and fix the cut from the sheet. Render the whole video only when the sheet is clean.

```
ffmpeg -v error -y -i <video> -vf "fps=2,scale=270:480,tile=8x3:padding=4:color=black" sheet-%02d.jpg
```
Each sheet holds 24 frames at two per second: sheet N, frame i (from 0) is second 12(N-1) + i/2.

## 2. The sheet check
Ask of every beat's still:
- **Is something happening, or is it a picture sitting there?** A still pose, a logo beside a number or a card of words is a beat to redo. Every beat is an action.
- **Does the first frame already show the promise?** Never a blank frame, a logo or a fade in at 0 seconds. Something is already moving.
- **Something changes every 2 to 4 seconds.** Never three word cards in a row.
- **Words read on a phone.** On a 1080 x 1920 frame nothing is under 34 px, labels are 38 to 42 px and captions about 84 px. A label that would need to be smaller gets shorter words, not smaller type.
- **Captions are 1 to 3 words at a time** and are hidden while a card on screen shows the same words. Numbers are digits ("100%").
- **Nothing sits on a face or on the main subject,** and no caption overlaps a card or the end card.
- **One accent colour per moment.**
- **No ghost of the last beat under the new one,** no counter parked on 0.
- **Words stay inside the safe area** (`instagram-posts.md` section 4, which holds both packs' numbers).

## 3. Sound
- **Hits only on real payoffs:** a number that lands, the cat coming out clean, the reveal. A short has 2 to 4 sounds besides the music.
- **No movement noise.** No whoosh, click or tick on every entrance, and no riser that swells before a moment. The pack's author had each of these rejected by the people he made videos for, even when the video he copied had them.
- **The voice sits on top, the music breathes between sentences.** The pack keeps music about 12 dB under the voice.
- **Never the same music as the last video.**
- **Loudness.** The pack's target for all three apps is about -14 LUFS with a true peak at or under -1 dBTP. Our story kit sets the voice at about -11 LUFS and the page video sits at about -16 (`page-video`). Measure a finished short and write the two numbers beside the draft. Whether ours should move to -14 is open (JUDGMENT, not tested by us):
```
ffmpeg -hide_banner -i <video> -af loudnorm=print_format=summary -vn -f null - 2>&1 | grep -E "Input Integrated|Input True Peak"
```
- Our own rule on licensed sound stands (`short-video-format.md`, Music and sound). The pack uses trend songs on Instagram and TikTok and only its own music on YouTube, because a claim there can strike the channel. We use only our own or properly licensed music everywhere.

## 4. The cover
Without a picked cover Instagram takes frame 0, often a blank or a blink.
1. Sheet of the first 3 seconds, then pick the moment where the subject is clear and the hook words are fully in:
```
ffmpeg -v error -y -ss 0.1 -t 3 -i <video> -vf "fps=10,scale=270:-1,tile=6x5" -frames:v 1 hook-sheet.jpg
ffmpeg -v error -y -ss <t> -i <video> -frames:v 1 -q:v 2 cover.jpg
```
2. The profile grid crops a vertical cover to its middle 3:4, so the key picture and words sit between y 240 and y 1680.
3. TikTok takes a time in the video, never a picture: note the cover time beside the file.

## 5. The export
- 1080 x 1920, 30 fps, H.264, AAC 48 kHz. Square is 1080 x 1080, wide is 1920 x 1080.
- Check the file decodes whole before it is handed over. No output means clean:
```
ffmpeg -v error -i <video> -f null -
ffprobe -v error -show_entries format=duration:stream=codec_name,width,height -of compact <video>
```
- A light copy for apps that cap upload size (the pack keeps it under 30 MB): video bitrate in kb/s is about 28 x 8000 / seconds, minus 160 for sound, encoded with `-c:v libx264 -preset slow -b:v <rate>k -maxrate <rate>k -bufsize <2 x rate>k -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart`. Keep the full quality file for YouTube.

## 6. The words that go with it
- **A YouTube Shorts title is under 60 characters** (a long video under 70), and for us opens with the game name (`short-video-format.md`, Captions).
- **Nothing the video does not show.** Every name and number in the caption is in the video.
- **Hidden characters.** Text copied between apps can carry characters nobody sees, which break a caption oddly. Check a caption file before it goes on a draft card; no output means clean:
```
grep -n -e $'\xe2\x80\x8b' -e $'\xe2\x80\x8c' -e $'\xe2\x80\x8d' -e $'\xe2\x81\xa0' -e $'\xef\xbb\xbf' -e $'\xc2\xad' <file>
```
  A hit inside an emoji built from two pictures is normal; any other is deleted. Skill `unslop` stays the last pass on the words themselves.

## 7. One line per post, kept beside the video
The pack keeps three small files per video and one log, so nothing is made twice and anyone can tell where a video went:
- the script, with its hook shape named;
- the post text (title, caption, tags), one heading per app;
- where it went: one line per app with date, time and the link once live;
- one log for all videos, one line per script: date, slug, hook shape, first line.

Ours are in `../videos/` in this shape since 2026-12-23 (issue 4116): one folder per video with `script.md`, `post.md` and `where.md`, the log in [videos](../videos/README.md), and the page engine once in `../videos/engine/`. The video files and models stay in the shared folder (`work/<issue>-<name>/`), with results in Buffer.

## 8. Measure someone else's edit instead of eyeballing it
For a video we were given as a model (a saved file, or one a PC thread saved; the cloud cannot fetch reels, `../research.md` section 5). Most of a style is what single frames do not show: the cutting and the sound. All of these ran on a cloud thread on 2026-12-23.

**Cuts.** Seconds per shot = length / (lines in `cuts.txt` + 1):
```
ffmpeg -hide_banner -i <video> -vf "scdet=threshold=12" -an -f null - 2>&1 | grep -o "scd.time: [0-9.]*" | cut -d' ' -f2 > cuts.txt
ffprobe -v error -show_entries format=duration -of csv=p=0 <video>
```
**Frames.** The sheets of section 1. Read every sheet and write down: the layouts, where captions sit and how a word appears, how big pictures and stickers are, what the first 2 seconds and the last 3 show, bright and flat or dark and contrasty.

**Sound, as a picture.** A cloud thread cannot hear, but it can read a spectrogram:
```
ffmpeg -v error -y -i <video> -lavfi "showspectrumpic=s=3000x500:legend=0:scale=log:stop=11000" spectrum.png
```
The picture is 3000 px wide, so second t sits at x = 3000 x t / length. Read it beside `cuts.txt`. A thin bright stroke high up is a click, a wide low one is a boom, a rising smear is a whoosh, a dark gap across the steady music band is the music dropping out. Regular low strokes are the beat: strokes in 10 seconds x 6 is the tempo. To look closely at one cut, add `-ss <cut - 1> -t 2` before `-i` and use `s=1000x500`.

**Zooms.** On the sheets, measure how tall the main subject is as a share of the frame on about ten frames. A size jump at a cut is a new framing, a jump inside a shot is a punch in, slow growth is a push. The pack's limits from its own rejected copies: a punch in at most about every 4 seconds, never over 1.15 times, held until the next cut.

**Pace, in two numbers (issue 5007).** Picture changes in the first 10 seconds, and words a minute: the words spoken, counted from the captions, x 60 / the seconds from the first word to the last. Ours to hold them against are in `instagram-posts.md` section 3. The first number, from `cuts.txt`:
```
awk '$1 < 10' cuts.txt | wc -l
```
**Mark every finding "measured" or "my guess".** Length, cuts and words a minute are measured. Why a video spread is always a guess.

**Compare ours beside theirs,** same seconds, theirs on top:
```
ffmpeg -v error -y -i <theirs> -i <ours> -filter_complex "[0:v]fps=1,scale=216:384,trim=end_frame=15,tile=15x1[a];[1:v]fps=1,scale=216:384,trim=end_frame=15,tile=15x1[b];[a][b]vstack" -frames:v 1 compare.jpg
```
Go frame by frame: word size, how much of the frame pictures fill, colour, no fade where theirs cuts hard. Fix every gap before Derek sees it.

**What is never copied** is `competitor-ad-breakdown.md` step 6: we take the format, never art, music, characters or words. The numbers go in the breakdown's rows (length, seconds per shot, sounds per video).

## 9. A library of our own takes
Recording eats Derek's PC time, so a take is worth finding again. The pack's way for a folder of clips: scan each once with ffprobe (length, size, date), make one small sheet of six frames per clip, write one line per clip in a single text file (id, length, upright or wide, date, a short title, mood, keywords, used in which video), and search that file with grep before asking for a new recording. Not built for us yet. It fits the takes on the PC and the shared folder; a `tools` issue would build it.

## What we did not take
The pack's render engine (a talking head over a paper board), Treg (a paid service that posts and reads other accounts' numbers; we post through Buffer on Derek's say), ElevenLabs (Derek, 2026-11-24: not ElevenLabs), Codex pictures, voice dubbing, and the pack's upsell to its paid course. Reasons per skill are in the notes.
