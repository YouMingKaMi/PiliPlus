<div align="center">
  <img width="140" height="140" src="assets/images/logo/logo.png" alt="PiliPlus Focus Logo" />
  <h1>PiliPlus Focus</h1>
  <p><a href="README.md">中文</a> | English</p>
  <p><strong>A distraction-free, search-first third-party Bilibili client</strong></p>
  <p>Customized from <a href="https://github.com/bggRGjQaUbCoE/PiliPlus">PiliPlus (v2.2.1)</a> · Built with Flutter for focused Android viewing</p>
</div>

---

## Overview

**PiliPlus Focus** turns Bilibili from an algorithmic recommendation feed into an intentional search & subscription tool.

Built on top of the open-source Flutter client **PiliPlus** (which already omits official bloat such as mall/shopping tabs, splash ads, and game centers), this fork goes further by removing recommendation feeds, trending search prompts, and ranking/live entry points.

### Core Experience

- **Search (Default Home)**: An optically centered minimalist search page supporting light, dark, pure-black OLED, and Material You themes—with zero hot-search placeholders or trending lists, quick shortcuts to **Favorites / History / Watch Later**, instant UID jump on numeric input, and smooth keyboard-aware transitions.
- **Following Dynamics**: Shows updates from creators you actually follow (All / Videos / Articles / By Creator), filtering out unfollowed feed insertions and removing the live-stream shortcut.
- **Mine**: Account management, offline downloads, watch history, favorites, watch later, subscriptions, and full playback/theme settings.
- **Video Playback**: Keeps full PiliPlus playback capabilities (high-quality streams, danmaku, comments, speed control, background audio, PiP, SponsorBlock, offline cache). Related video recommendations are **off by default** and can be re-enabled anytime in *Settings → Play Settings*.

---

## Key Differences from Upstream PiliPlus (v2.2.1)

| Area | Upstream PiliPlus | PiliPlus Focus |
| :--- | :--- | :--- |
| **Landing Screen** | Recommendation feed, Hot, Bangumi, Live tabs | **Centered minimalist search page** + Favorites / History / Watch Later shortcuts |
| **Bottom Navigation** | Home / Dynamics / Library | Streamlined to **Search / Dynamics / Mine** |
| **Search** | Trending keywords, default hot-search hints | **Trending & hot-search removed**; keeps search suggestions & local history |
| **Dynamics** | Includes live/extra entry points | Following-only feed with bounded auto-pagination and no live shortcut |
| **Related Videos** | Enabled by default | **Disabled by default** (toggleable in Settings) |
| **Deep Links** | Opens live square & rankings | Blocks `bilibili://livearea` and `bilibili://rank` |
| **Android Package ID** | `com.example.piliplus` | `com.example.piliplus.focus` (installs alongside upstream & official apps) |

---

## Building

Requires **Flutter 3.47.9**, Android SDK/NDK, and applying upstream SDK/package patches defined in `lib/scripts/patch.ps1`:

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64 --no-pub
```

You can also trigger `.github/workflows/build.yml` via GitHub Actions (`Run workflow`) to build APKs in the cloud.

---

## Credits & License

- Licensed under **GPL-3.0**, following upstream [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus).
- Thanks to [guozhigq/pilipala](https://github.com/guozhigq/pilipala), [orz12/PiliPalaX](https://github.com/orz12/PiliPalaX), [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus), [bilibili-API-collect](https://github.com/SocialSisterYi/bilibili-API-collect), and [media-kit](https://github.com/media-kit/media-kit).
