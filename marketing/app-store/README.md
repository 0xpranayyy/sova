# App Store images

> **Don't upload these yet.** The app screens inside them are hand-made stand-ins. Apple requires screenshots of the real app. Replace them first, as described below.

| Folder | Size | For |
| --- | --- | --- |
| `6.9-inch/` | 1320 × 2868 | iPhone, large display |
| `6.7-inch/` | 1290 × 2796 | iPhone, large display (alternative) |
| `6.3-inch/` | 1206 × 2622 | iPhone, medium display |
| `13-inch-iPad/` | 2064 × 2752 | iPad |
| `apple-watch/` | 422 × 514 | Apple Watch Ultra |
| `header-and-search/` | see file names | App Store feature artwork |
| `in-app-purchases/` | 1024 × 1024 | The three Sova Plus products |
| `banner-*.png` | 1920 and 3840 wide | Website, social, press |

Upload the iPhone screenshots in this order:

1. **Your day, beautifully done.** Today
2. **Just type it. Sova gets it.** Quick add
3. **Habits that bloom.** Rituals
4. **Every task has a day.** Tasks
5. **Big goals, small steps.** Goals
6. **See how far you've come.** Insights

## Put in the real screens

1. Install the latest build from TestFlight and take screenshots on the device: any iPhone with Face ID, plus an iPad and an Apple Watch for those sets. The simulator works too. Fill the app with example tasks first, because these pictures are public.
2. Save them as PNG files with these names:

| Folder | Files |
| --- | --- |
| `studio/captures/iphone/` | `today`, `capture`, `tasks`, `rituals`, `goals`, `insights`, plus `dawn`, `evening`, `dark` and `done` for the website |
| `studio/captures/ipad/` | `today`, `tasks`, `rituals`, `goals`, `insights` |
| `studio/captures/watch/` | `today`, `rituals`, `water`, `tasks`, `done` |

3. Run `node marketing/app-store/studio/build.js`. It needs Node and Playwright (`npm install playwright`, then `npx playwright install chromium`).

This rebuilds every image here, the press kit and the screens on the website. The last lines list anything that is still a stand-in; upload only when that list is empty. To rebuild a few, add part of a file name: `node marketing/app-store/studio/build.js 6.9-inch`.

`DO-NOT-UPLOAD-search-preview-mockup.png` still shows the old design.
