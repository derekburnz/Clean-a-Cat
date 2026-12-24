# The "in this world" trend voice, for free (issue 4160, 2026-12-23)

Derek, 2026-12-23: "do a deep dive on how to get the "in this world" roblox trend voice for free and get it and send me samples to check here make sure the sentences still sound spoken naturually and not robotic". About our story voice the same evening: "the voice still sounds like a little reverbed and not proper english talking".

## 1. What the trend voice is
Nobody who makes these videos has said which voice they use. Everything below is from guides, and every guide we found is written by someone who sells a voice or video tool, so take each with a grain of salt.

| Claim | Who says it | How far to trust it |
|---|---|---|
| The voice is ElevenLabs "Adam", a stock deep American male voice, not a private clone | A Medium post by the maker of inthistown.io; a Reddit answer quoted on inthistown.io; "AI answers" quoted by ovideo.io | Likely, never confirmed. ovideo.io and inthistown.io both say no creator has confirmed it |
| The sound comes from playing a normal read about 1.25 to 1.4 times faster "like a tape", so the pitch rises with the pace (about 2.5 to 4.5 semitones) | The same Medium post and inthistown.io | Fits what we measured before: the November Cat Cafe stories that did best had a clean, higher voice near 187 Hz |
| The pace of three original videos is 226, 240 and 263 words a minute, with pauses cut under about 0.12 s | inthistown.io (its own measurement) | Plausible, not checked by us (video sites cannot be fetched from a cloud thread) |
| The free stand-in is Kokoro `am_adam` | The Medium post | True that it exists and is free; it is the voice we already used, and Kokoro's own voice list grades it the lowest of its American male voices |

Sources: https://jackcooper7.medium.com/what-voice-do-in-this-town-and-in-this-world-videos-use-b7311f193fb3 , https://ovideo.io/resources/in-this-town-roblox-voice , https://inthistown.io/in-this-town-ai-voice (all read 2026-12-23).

## 2. Free ways, and whether a posted video may use them
| Way | Free | Allowed in posted videos | Runs on a cloud thread | Tried |
|---|---|---|---|---|
| Kokoro (model and voices Apache 2.0), through `kokoro-onnx`, with misaki phonemes (Apache 2.0) | Yes, local | Yes | Yes, files from GitHub releases | Yes, samples 2 to 5 and 7 |
| Supertonic 3 (model OpenRAIL-M: use allowed with rules against harm and passing as a real person; code MIT), through `sherpa-onnx` | Yes, local | Yes | Yes | Yes, sample 6. Two of its male voices misread "spa froze" |
| ElevenLabs Adam itself | Free plan exists | No: the free plan has no commercial license (ovideo.io's reading of the plans); paid from 6 dollars a month. Derek 2026-11-24: no ElevenLabs | Needs an account and key | No |
| inthistown.io voice maker | 3 a day, 300 words, no sign up | Its page says yes, also in videos that earn money | No (site not reachable from here); a person can use it in a browser | No. Its maker's own post points to Kokoro `am_adam`, so expect the voice we already had |
| CapCut or TikTok text to speech | Yes, inside the apps | Inside those apps' own terms | No, needs the app and an account | No |
| Chatterbox (MIT), Pocket TTS (CC BY 4.0, needs a voice to copy) | Yes, local | Yes | Not today: their files are on a site this environment cannot reach | No |
| Piper voices | Yes | Depends on each voice's data set, several are not for commercial use | Yes | No, skipped for the license |

## 3. What was wrong with our story voice
There is no echo or reverb effect anywhere in the voice, the mix or the video file (checked `voice5.py`, `mix3.py` and the draft's sound track: AAC at 197 kb/s). A speech checker reads today's voice back with no wrong word, so the fault is in how it sounds, which a cloud thread cannot hear. What is different in the new recipe, each a likely cause:
1. `kokoro-onnx` turned text into sounds with espeak. Kokoro was trained on misaki's sounds. `voice6.py` uses misaki.
2. `am_adam` is the lowest graded American male voice in Kokoro's own list. `am_michael`, `am_puck` and `am_fenrir` are graded highest.
3. The voice was raised 4 semitones and read at 1.22 times its normal pace, about 300 words a minute inside a line. The trend sits near 265. `voice6.py` raises 3 semitones and sets the pace per voice to about 265.
4. The mix ran the voice through a 2:1 compressor with make up gain, which took 5 dB off the gap between loud and quiet parts (crest 17.0 dB to 12.1 dB), so breaths and word tails come up. For the new voice, leave the compressor off the voice and keep the music ducking.

## 4. The samples
Shared folder `work/4160-trend-voice/samples/`, the same 14 lines (the start of the Comet and Ember stories) in each, voice only with no music, all at the same loudness (-20 LUFS).

| File | What it is |
|---|---|
| `1-today.mp3` | The voice in the Ember and Comet drafts, with the mix's compressor |
| `2-adam-clean.mp3` | Kokoro `am_adam`, new recipe. **Derek's pick** |
| `3-adam-michael-blend.mp3` | An even blend of `am_adam` and `am_michael`, new recipe |
| `4-michael.mp3` | Kokoro `am_michael`, new recipe. Our pick before he listened |
| `5-puck.mp3` | Kokoro `am_puck`, new recipe |
| `6-supertonic.mp3` | Supertonic 3 male voice 6, up 4 semitones |
| `7-michael-no-speed-up.mp3` | `am_michael` at its own pitch and a normal pace, to hear the voice without the trend's speed up |

How each was checked, since a cloud thread cannot listen:
- Read back to text with whisper small.en: all seven come back with every word right.
- Pace and pitch measured: 192 to 204 words a minute over the whole clip with the story's pauses, about 265 inside a line; middle pitch 147 to 160 Hz for the Kokoro samples (today's is 166 Hz, sample 7 is 120 Hz).
- Loudness -20.3 LUFS on every file, no clipping (highest peak 0.88).
- Between lines the track is digital silence, so nothing rings on after a line.
- DNSMOS (Microsoft's listening score model, 1 to 5, overall): today 3.30, the new ones 3.14 to 3.36. The gaps are too small to rank voices by; it only shows none is broken.
None of these can say which voice sounds most natural. Derek's ear decides.

**Derek's pick, 2026-12-23:** "number 2 adam clean for voice". Every story voice is `voice6.py --voice am_adam --semis 3 --pace 1.17`, with no compressor on the voice in the mix.

## 5. To run it
Python 3.12 (misaki's spacy does not build on 3.13): `uv venv --python 3.12`, then `uv pip install kokoro-onnx "misaki[en]" soundfile numpy librosa pyloudnorm sherpa-onnx`, then `uv pip uninstall spacy-curated-transformers curated-transformers curated-tokenizers` (they break spacy's load with a new torch and are not needed). Model files, both from GitHub releases: `kokoro-v1.0.onnx` and `voices-v1.0.bin` from `thewh1teagle/kokoro-onnx` (tag `model-files-v1.0`); for Supertonic `sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2` from `k2-fsa/sherpa-onnx` (tag `tts-models`). Then `python voice6.py <name> --voice am_adam --semis 3 --pace 1.17 --models <folder>/ --dir <folder with name.txt>`.

Pace per voice for about 265 words a minute inside a line: `am_adam` 1.17, `am_adam+am_michael` 1.2, `am_michael` 1.23, `am_puck` 1.0, Supertonic 6 1.0.

Back to the [growth guide](CONTEXT.md)
