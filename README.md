# Cinema Taste (الذائقة السينمائية) for iPhone and Android

**Your film and series journal: rate what you watch, keep your lists, and see what fits your taste.**

[![Watch the Cinema Taste demo](docs/demo.gif)](https://youtu.be/lrPomwsg-tA)

**[Watch the full video on YouTube](https://youtu.be/lrPomwsg-tA)**.

<p align="center">
  <a href="#install"><img src="https://img.shields.io/badge/iPhone-how%20to%20install-111111?style=for-the-badge&logo=apple&logoColor=white" alt="Install on iPhone"></a>
  &nbsp;
  <a href="https://github.com/ibnkabed/cinema-taste-app/releases/latest/download/CinemaTaste.apk"><img src="https://img.shields.io/badge/Android-download%20CinemaTaste.apk-2e7d32?style=for-the-badge&logo=android&logoColor=white" alt="Download CinemaTaste.apk for Android"></a>
</p>

No AI model and no account: the journal stays on your phone. The app speaks English or Arabic, following the phone's language, in light or dark.

## What it does

- **Tonight:** the best of what you want to watch, ranked by how well it fits your taste, new seasons of series you follow, and the titles you loved.
- **Discover, with no key:** a list of well-known films and series kept in the app, by kind and genre, with a line about each. Add your own free TMDb API key to search every film and series, with posters, ratings and what is new this week.
- **How it fits you, and why:** each title's page shows its number and the reasons behind it, such as "Drama: you give it 4.5 of 5 on average, from 4 titles".
- **My lists:** «To watch» holds what you decided on; «Considering» holds what you are not sure about yet. Every move can be undone.
- **Watched:** your ratings, what mattered in each title (story, characters, pace, atmosphere, ending), your notes, seasons watched, and an archive.
- **My taste:** the genres you rate highest and lowest, and what matters to you, from your own ratings.
- **My library (optional):** link your own Jellyfin server to mark the titles you already have.
- **Export and import** of the whole journal as one JSON file, without your keys.

The number is plain arithmetic worked out on the phone: 50 is neutral, and each genre you rated moves it up or down.

## Install

**iPhone (from a Windows PC):**

1. Download [Downloadal.exe](https://github.com/ibnkabed/cinema-taste-app/releases/latest/download/Downloadal.exe), the free tool for **installing iOS apps from Windows**. It needs Apple Devices (or iTunes) from the Microsoft Store. Windows SmartScreen may warn that it is unsigned: choose **More info**, then **Run anyway**.
2. Download [`CinemaTaste-unsigned.ipa`](https://github.com/ibnkabed/cinema-taste-app/releases/latest/download/CinemaTaste-unsigned.ipa): Downloadal picks it up from your Downloads folder by itself. Connect the iPhone by cable and unlock it, type your Apple Account in Downloadal (a free one is enough) and press **Install** beside Cinema Taste. Downloadal signs it with your account and installs it. It needs iOS 17 or later.
3. The first time, on the iPhone: turn on Developer Mode (Settings › Privacy & Security), then trust your account (Settings › General › VPN & Device Management).

With a free Apple Account an installed app runs for 7 days. Downloadal renews it by itself every 5 days (a setting you can change) when the iPhone is on the same Wi-Fi (or the cable). Your password goes to Apple only, and is kept in Windows Credential Manager only if you tick "Remember". Downloadal's source code is in [ibnkabed/downloadal-desktop](https://github.com/ibnkabed/downloadal-desktop).

On a Mac, or to use another sideloading tool, `CinemaTaste-unsigned.ipa` stays in the release.

**Android:** download `CinemaTaste.apk` from the same release and open it on the phone (allow installing from your browser or file manager once). 

## Privacy

The app has no account, no ads and no analytics, and sends your journal nowhere. The network is used only when you add your own TMDb key or Jellyfin server.

The full policy, in English and Arabic: [PRIVACY.md](PRIVACY.md).

## Build it yourself

[XcodeGen](https://github.com/yonaskolb/XcodeGen) with `ios/project.yml`; the app uses no third-party package. GitHub Actions builds the unsigned IPA in [`.github/workflows/build.yml`](.github/workflows/build.yml).

The Android app is in [`android/`](android) (Kotlin and Jetpack Compose, Gradle). GitHub Actions builds and tests it in [`.github/workflows/android.yml`](.github/workflows/android.yml).

## Credits

Film data from [TMDb](https://www.themoviedb.org) when you add your key. This product uses the TMDb API but is not endorsed or certified by TMDb.

## Support

A problem or a question? Write on the [support page](https://ibnkabed-support.pages.dev/?app=cinema-taste&lang=en), or choose Support in the app.

## License

MIT. See [LICENSE](LICENSE).

The [`downloadal/`](downloadal) folder is the source of `Downloadal.exe`, the free Windows tool on this repository's Releases, under its own license, GPL-3.0-or-later ([downloadal/LICENSE](downloadal/LICENSE)).

Copyright (c) 2026 IbnKabed
