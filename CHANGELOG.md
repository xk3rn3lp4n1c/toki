# Changelog

All notable changes to toki, in reverse chronological order. toki uses semantic versioning; release dates are recorded here rather than in the version number.

## 2.0.0 — 2026-12-05

**Pixel companions, circular progress, and a calmer layout.**

Ten tiny animals move into the widget. Color control gets a pop-up color wheel and a hex input, both layouts move progress into a ring around the play button, and the full widget becomes shorter and quieter.

### Added

- Ten pixel companions: cat, corgi, frog, capybara, penguin, fox, duck, axolotl, raccoon, and hamster.
- 32 unique pixel-art frames per companion (320 frames total), with unique gaits, a signature trick, and happy, sad, angry, tired, sleepy, and curious moods.
- Timer-aware pet behavior: celebrations, final-five-second determination, hover greetings, idle sadness, and naps.
- Companion settings for species, energy, separate full and mini pet sizes, and per-animal coat colors.
- A **More colors…** popover with an interactive hue/saturation wheel, brightness slider, and current color readout.
- A hex color input with support for 3-digit and 6-digit values.
- Independent clock size sliders for the full and mini layouts.
- A version history sheet, opened by clicking the version in Settings.
- A full-widget roaming layer for the pet that stays behind the clock, buttons, and progress ring.

### Changed

- Replaced the full and mini linear progress bars with a circular progress ring around the play/pause button.
- Removed the mini ring/bar preference; the mini layout now always uses the ring.
- Reduced the full widget height from 168 to 148 points now that the progress row is gone.
- Settings is now a normal desktop window instead of always-on-top.
- Settings scrolls without a visible scrollbar and uses a fixed footer.
- Removed the sprite-sheet preview from Settings to keep the companion controls compact.
- The pet is a non-interactive background layer, so larger sizes never move or block the interface.
- Aligned Settings toggle switches to the trailing edge of their cards.
- The Mood check stage now follows light and dark appearance, with a soft pixel sky and clouds.

## 1.0.0 — 2026-12-03

**The first quiet toki release.**

A small, focused Pomodoro widget for macOS with full and mini layouts.

### Added

- A floating, draggable toki widget with full and mini layouts.
- Pomodoro focus sessions, short and long breaks, four-session cycles, and optional auto-starting breaks.
- Custom timer lengths and a live countdown in the menu bar.
- The adaptive matcha theme, custom colors, photo and looping-video backgrounds, and idle opacity controls.
- Generated focus ambience, completion chimes, custom sounds, and haptic feedback.
- Menu bar controls, Settings, About, an installer, and persistence for position, size, timer, appearance, and sound.
