# Cinema Taste (الذائقة السينمائية) for iPhone

**Your film and series journal: rate what you watch, keep your lists, and see what fits your taste.**

No AI model and no account: the journal stays on your iPhone. The app speaks English or Arabic, following the phone's language.

## What it does

- **Home:** what to watch next, ranked by how well it fits your taste, new seasons of series you follow, and the titles you loved.
- **My lists:** «To watch» holds what you accepted; «Watchlist» holds candidates you are still considering.
- **Discover:** search films and series with posters, and see what is trending this week (needs your own free TMDb API key).
- **Watched:** your ratings, what mattered in each title (story, characters, pace, atmosphere, ending), your notes, seasons watched, and an archive.
- **My taste:** the genres you rate highest and what matters to you, computed from your own ratings.
- **My library (optional):** link your own Jellyfin server to mark the titles you already have.
- **Export and import** of the whole journal as one JSON file.

The fit score is plain arithmetic: 50 is neutral, and each genre you rated moves it up or down.

## Install

1. Download `CinemaTaste-unsigned.ipa` from this repository's latest release.
2. Install it with [Sideloadly](https://sideloadly.io) and an Apple ID. It needs iOS 17 or later.

## Build it yourself

[XcodeGen](https://github.com/yonaskolb/XcodeGen) with `ios/project.yml`; the app uses no third-party package. GitHub Actions builds the unsigned IPA in [`.github/workflows/build.yml`](.github/workflows/build.yml).

## Credits

Film data from [TMDb](https://www.themoviedb.org) when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.

## License

MIT. See [LICENSE](LICENSE).

Copyright (c) 2026 IbnKabed

## خريطة الملفات

- `ios/` — أساسي: كود تطبيق iPhone بـ SwiftUI ومشروع XcodeGen.
- `.github/` — أساسي: بناء IPA على GitHub Actions.
- `backups/` — بيانات: النسخة الاحتياطية الواحدة يجددها أداة النسخ الاحتياطي، خارج Git.
- `exports/` — مولَّد: مخرجات تصدير محلية، خارج Git ويجوز حذفها.
