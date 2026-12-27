# The launch film

Three cuts, all drawn from the app's own shapes. There are no phone screens in them, so they stay true when the app changes.

| File | Size | Length | For |
| --- | --- | --- | --- |
| `Sova-Launch-Film.mp4` | 1080 × 1920 | 30 s | Reels, TikTok, Shorts, Stories |
| `Sova-Launch-Film-16x9.mp4` | 1920 × 1080 | 30 s | YouTube, X, the website |
| `Sova-Teaser.mp4` | 1080 × 1920 | 15 s | A shorter post or an ad |

Every scene is one solid color and slides up over the last. The music is 120 BPM in C major: marimba, glockenspiel, a round bass and a soft kick. Ticks, pops and slides land on the beat. The film has no speech, so it also works with the sound off.

| Time | Color | On screen | What happens |
| --- | --- | --- | --- |
| 0–3 | Yellow | **So much to do.** | Paper slips pile up: Pay rent, Call Mom, Gym… |
| 3–5.5 | Sky | **Meet Sova.** | The owl rises, looks around and hoots. The beat starts |
| 5.5–10 | Coral | **Just type it. Sova gets it.** | "Call Mom tomorrow 6pm !!" lights up, then becomes a slip |
| 10–14 | Leaf | **Habits that bloom.** | Four rituals tick, and the flower opens |
| 14–18 | Pink | **Big goals, small steps.** | The owl hops up the mountain, from 25% to 100% |
| 18–22 | The day's colors | **Morning. Afternoon. Evening. Good night.** | The sun crosses, tasks clear, the owl falls asleep |
| 22–26 | Violet | **4 to go. … All done.** | Tasks slide away one by one, and the owl celebrates |
| 26–30 | Sky | **Sova.** Your day, beautifully done. | The icon, the owl and "For iPhone, iPad and Apple Watch" |

The teaser uses Meet Sova, Just type it, All done and the end card.

## Change it

The scenes are in `film/scenes.js` and the music is in `film/score.py`. Then run:

```bash
node marketing/film/render.js
```

It needs Node, Playwright, ffmpeg, and Python with NumPy. Add `film-9x16`, `film-16x9` or `teaser-9x16` to build only one.

The older films, social images and wallpapers are in `archive/`.
