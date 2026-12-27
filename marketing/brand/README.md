# Sova brand kit

- **`Sova-Brand-Kit.zip`**: send this one to press, partners and designers. It holds everything in `kit/`.
- **`kit/`**: the guidelines (PDF), logos, colors, fonts and drawings.
- **`wallpapers/`**: six for iPhone (1320 × 2868) and six for iPad (2752 × 2752).
- **`icons/`**: the app icons as vectors.
- **`../social/`**: cover, banner, profile picture, story, link card, YouTube thumbnail and a five-part carousel.

Everything except the icons is built from one set of drawings. To rebuild it all:

```bash
node marketing/brand/studio/build.js
```

It needs Node, Playwright, zip, and Python with fontTools.
