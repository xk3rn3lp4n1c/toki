# toki

A small, quiet Pomodoro widget for macOS. Deep matcha, warm cream, no clutter — just the time, a gentle progress line, and a place to focus.

Designed & built by [@itsrabayadg](https://itsrabayadg.com) · [hello@itsrabayadg.com](mailto:hello@itsrabayadg.com)

![macOS 15+](https://img.shields.io/badge/macOS-15%2B-1C2A21)
![SwiftUI](https://img.shields.io/badge/SwiftUI-AppKit-A9C68F)

## Features

- **Floating, draggable widget** — always on top, borderless, with native shadows.
- **Resizable** — drag the corner grip. The layout reflows at the new size instead of scaling a bitmap, so type stays crisp.
- **Mini variant** — just the countdown and play/pause, with the progress shown as a ring around the button or a neat bar below. Compact layouts have their own idle opacity and wake on hover.
- **Auto-dim** — idle widgets fade into the desktop, with separate 20–100% opacity settings for the regular and compact layouts. Running timers stay fully visible.
- **Light & dark** — the default Matcha theme follows your system appearance: pale matcha by day, deep matcha by night.
- **Custom backgrounds** — a matcha tone, any color, a local photo, or a local looping video. Media is aspect-filled with a matcha scrim for legibility.
- **Focus ambience** — generated brown noise, rain, or ocean beds to help you settle in. Choose a sound, set its volume, and it plays along with focus sessions. Everything is synthesized locally and works offline.
- **Custom timers** — set any focus length up to 3 hours, plus custom short and long breaks.
- **Four-session cycles** — the dots keep your place; a long break arrives after four focus sessions.
- **Pomodoro flow** — optional auto-start breaks, mode switching from the menu or right-click menu.
- **Completion sound** — use the system chime or choose your own local audio file. Preview it from Settings.
- **Haptics** — light taps on the controls, switches, tabs, and each of the final five seconds (on supported Force Touch trackpads).
- **Installer** — a square 520×520 disk image window, centered on screen, with the frog clipped into the bottom-left, direct app/Applications icons, a sharp 2× background, and a matching disk-image icon.
- **Menu bar companion** — live countdown while running, with quick controls, layouts, focus sounds, and Settings.
- **About window** — developer, website, and email links.
- **Remembers everything** — position, size, background, durations, sound, and layout persist between launches.
- **No dependencies** — pure SwiftUI + AppKit, built with Swift Package Manager.

## Build & run

Requires macOS 15 or newer and the Xcode command line tools.

```bash
./build.sh --open
```

This compiles a release build, renders the app icon, assembles `dist/toki.app`, ad-hoc signs it, and opens it.

To build without launching:

```bash
./build.sh
open "dist/toki.app"
```

To make a drag-to-Applications disk image:

```bash
./build-dmg.sh --open
```

That builds the app, stages it with an `Applications` shortcut, applies the centered square Finder layout and frog background, and writes `dist/toki.dmg`. Use `--no-build` to package an already-built app without rebuilding.

The app is a menu bar accessory (`LSUIElement`), so it has no Dock icon. Quit it from the timer icon in the menu bar or by right-clicking the widget.

## Controls

| Action | How |
| --- | --- |
| Start / pause | Click the round play button, or use the menu bar |
| Reset current timer | Click the reset arrow |
| Move the widget | Drag anywhere on the card |
| Resize | Drag the corner grip (full layout) |
| Mini / full | Header button, right-click menu, or **Layout** in the menu bar |
| Focus sound | Speaker button in the header, right-click menu, or menu bar → **Focus Sound** |
| Switch focus / break | Right-click the widget, or **Mode** in the menu bar |
| Change timers | Click **of X min**, the gear, or menu bar → **Settings…** |
| Choose a background | Settings → **Style** |
| Widget opacity | Settings → **Style** → opacity sliders (20–100%) |
| Choose sounds | Settings → **Sound** |
| About / developer | Settings → **About**, right-click → **About toki**, or menu bar |
| Reset position / size | Right-click menu or menu bar |
| Quit | Menu bar → **Quit toki** |

## Project layout

```
Sources/Toki/
  AppMain.swift           App entry point
  AppDelegate.swift       Panel, menu bar item, dimming, positioning, windows
  TokiModel.swift         Timer state machine, settings, haptics and persistence
  WidgetView.swift        Full widget, mini widget, background composition
  SettingsView.swift      Tabbed settings window
  SettingsNavigation.swift Shared settings tab state
  AboutView.swift         About window
  FrogMark.swift          The toki frog mark used in the UI
  MediaBackgrounds.swift  Local photo and looping-video backgrounds
  Ambience.swift          Procedurally generated focus sounds
  Theme.swift             Adaptive palette, metrics, typography helpers
  HoverTrackingView.swift Reliable hover tracking for non-activating panels
icon.png                  Source artwork for the app icon and frog mark
Assets/icon-transparent.png  Padded transparent app icon rendered from icon.png
Assets/dmg-background.png  Square installer background
Assets/volume-icon.icns   Frog volume icon for the disk image
build.sh                  Builds dist/toki.app and renders the .icns with sips
build-dmg.sh              Packages dist/toki.dmg with an Applications shortcut
```

## Notes

- The app is ad-hoc signed, not notarized. That's fine for personal use; for distribution you'll want a Developer ID signature and notarization.
- The app icon and the frog mark in the widget, Settings and menu all come from `icon.png`. The build pads it into a transparent square and copies it into the app as `Frog.png`; if ImageMagick isn't installed, the committed `Assets/icon-transparent.png` is used for the `.icns`.
- Backgrounds are local files only at the moment (photos and videos). Choose them from Settings → Style.
- Focus ambience is generated on device as a short PCM loop, so it works offline and has no bundled audio assets.
- Videos loop silently. Timers are session-only; quitting resets the current countdown.
- Preferences live in `~/Library/Preferences/com.local.toki.plist`.
