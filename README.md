<div align="center">

<img src="lib/assets/app_icon/app_icon.png" width="140" alt="Faith logo" />

# Faith

**Read. Study. Pray. Share the Gospel.**

A cross-platform Flutter app for Bible reading and study, prayer life, and evangelism and missions.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.7+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## ✨ Features

| | Feature | What it does |
|---|---|---|
| 🙏 | **Onboarding** | Guided setup for non-Christian and Christian users, including a Gospel message (*The Romans Road*). |
| 🏠 | **Home** | A dashboard that links to every section through its data cards. |
| ✝️ | **Gospel** | Gospel content, OpenStreetMap integration, offline maps, map markers, and contact management for soul winning and missions. |
| 🕊️ | **Pray** | Create, track, and share prayers, with swipe actions for status and deletion. |
| 📖 | **Read** | King James Version Bible reader with auto-scroll, bookmarks, and favorite verses. |
| 🔍 | **Study** | Strong's Greek and Hebrew numbers, KJV definitions, Webster's 1828 dictionary, and a notes manager for every verse. |

## 📸 Screenshots

<p align="center">
  <img src="lib/assets/screenshots/android/android_dashboard.png" width="260" alt="Faith dashboard on Android" />
</p>

<details open>
<summary><b>Android</b></summary>

<p align="center">
  <img src="lib/assets/screenshots/android/android_dashboard.png" width="180" alt="Android dashboard" />
  <img src="lib/assets/screenshots/android/android_gospel.png" width="180" alt="Android gospel" />
  <img src="lib/assets/screenshots/android/android_pray.png" width="180" alt="Android pray" />
  <img src="lib/assets/screenshots/android/android_read.png" width="180" alt="Android read" />
  <img src="lib/assets/screenshots/android/android_study.png" width="180" alt="Android study" />
</p>

</details>

<details>
<summary><b>Linux</b></summary>

<p align="center">
  <img src="lib/assets/screenshots/linux/linux_dashboard.png" width="480" alt="Linux dashboard" />
  <img src="lib/assets/screenshots/linux/linux_gospel.png" width="480" alt="Linux gospel" />
  <img src="lib/assets/screenshots/linux/linux_pray.png" width="480" alt="Linux pray" />
  <img src="lib/assets/screenshots/linux/linux_read.png" width="480" alt="Linux read" />
  <img src="lib/assets/screenshots/linux/linux_study.png" width="480" alt="Linux study" />
</p>

</details>

## 🚀 Getting Started

**Prerequisites:** [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.7.2`).

```bash
git clone https://github.com/yabets4/Faith.git
cd Faith
flutter pub get
flutter run
```

Run on a connected device, emulator, or desktop target (`flutter devices` lists them).

## 📘 How to Use

1. **Onboarding:** Create a profile once. It is stored on your device, and onboarding does not appear again. A skip button is available during testing only.
2. **Navigation:** Move between sections with the tabs or by tapping the dashboard cards. Every page has a menu button in the top right.
3. **Maps & Markers:** The world map uses online OpenStreetMap by default. For offline use, open the menu, choose *Select your own map*, frame the area, zoom in until street names show, then tap *Download Map*. Check the download size first, since it grows as you zoom in. Adding a marker creates a contact that you fill in and save before it appears on the map.
4. **Prayers:** Swipe right to change a prayer's status and left to delete it. Sharing requires *Unanswered* status. Social media sharing works. Offline export is not yet available.
5. **Bible Reader:** Tap a verse number to bookmark or favorite it. To use auto-scroll, enable it in Settings, go back, then tap full-screen mode (top left). Scrolling starts automatically.
6. **Bible Study:** Tap a verse number to add it to *Bible Notes*, then tap edit to write a note. Use the *Add Note +* button in Notes for study and personal notes. To open Webster's 1828 dictionary, search a word. Results include both dictionary and Bible entries.
7. **Backup & Export:** No backup option exists yet. Data can be lost during testing.

## 🗂️ Project Structure

```
lib/
├── main.dart          # App entry point
├── ui/                # Screens (home, gospel, pray, read, study, settings)
├── bible_data/        # KJV, Strong's numbers, and Webster's 1828 data
└── assets/            # Icons, map resources, and screenshots
android/ ios/ linux/ macos/ windows/ web/   # Platform runners
tool/                  # Helper scripts for data and icon generation
```

## 🤝 Contributing

Contributions are welcome. Fork the repository, create a branch, make your change, and open a pull request.

## 📄 License

Released under the [MIT License](LICENSE).
