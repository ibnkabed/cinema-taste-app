# Cinema Taste (الذائقة السينمائية) for iPhone and Android

**Your film and series journal: rate what you watch, keep your lists, and see what fits your taste.**

No AI model and no account: the journal stays on your phone. The app speaks English or Arabic, following the phone's language.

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

**iPhone:**

1. Download `CinemaTaste-unsigned.ipa` from this repository's latest release.
2. Install it with [Sideloadly](https://sideloadly.io) and an Apple ID. It needs iOS 17 or later.

**Android:** download `CinemaTaste.apk` from the same release and open it on the phone (allow installing from your browser or file manager once). 

## Build it yourself

[XcodeGen](https://github.com/yonaskolb/XcodeGen) with `ios/project.yml`; the app uses no third-party package. GitHub Actions builds the unsigned IPA in [`.github/workflows/build.yml`](.github/workflows/build.yml).

The Android app is in [`android/`](android) (Kotlin and Jetpack Compose, Gradle). GitHub Actions builds and tests it in [`.github/workflows/android.yml`](.github/workflows/android.yml).

## Credits

Film data from [TMDb](https://www.themoviedb.org) when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.

## License

MIT. See [LICENSE](LICENSE).

Copyright (c) 2026 IbnKabed

## خريطة الملفات

- `android/` — أساسي: تطبيق Android بـ Kotlin وCompose؛ و`android/store/` مواد المتجر محلية خارج Git، و`android/build` و`android/app/build` مولَّد.
- `ios/` — أساسي: كود تطبيق iPhone بـ SwiftUI ومشروع XcodeGen.
- `.github/` — أساسي: بناء IPA على GitHub Actions.
- `backups/` — بيانات: النسخة الاحتياطية الواحدة يجددها أداة النسخ الاحتياطي، خارج Git.
- `exports/` — مولَّد: مخرجات تصدير محلية، خارج Git ويجوز حذفها.
