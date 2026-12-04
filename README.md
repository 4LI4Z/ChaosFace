# 40C3 Model Citizen – Garmin Watch Face

<p align="center">
  <img src="docs/chaosface.gif" width="360" alt="ChaosFace in the Connect IQ simulator on a black fēnix 9 Pro 47 mm, cycling through accent colors while the Lucky Cat waves">
</p>

A hacky terminal-style watch face for Garmin Connect IQ, styled after the 40C3 style guide (Jersey 10 + Hack). Everything is drawn in a **single** color from the 40C3 palette. You can pick one of 11 colors in the watch face's settings in the Garmin Connect / Connect IQ app.

> Unofficial fan project. Not affiliated with or endorsed by the Chaos Computer Club (CCC).

## Features
- Large time in hex only (24h, e.g. `17:2A` = 23:42), set in Jersey 10 (key color 0) with a glow
- Shell prompt `modelcitizen@40c3:~$` with a blinking cursor
- The Lucky Cat from the style guide, waving every second
- Icons and the cat are packed as glyph fonts, so they are drawn at runtime in whichever color you picked
- Date (German weekday abbreviations)
- Steps (Icon_Boot) and the time of the next calendar event from your phone (sparkle icon). Garmin doesn't expose event titles, so tapping the row opens the watch's calendar instead
- Rotating footer, changes every minute:
  - Countdown `T-30d -> 40C3 Hamburg`; during the congress `DAY 2/4 // be excellent`
  - The 6-2-1 rule: `6h sleep|2 meals|1 shower`
  - `drink water, not only mate`
- Status line with style-guide icons: battery (Icon_USB), Bluetooth (Icon_Bitspider), notifications (Chaospost)
- AMOLED always-on mode: time only, dimmed, shifts every minute to prevent burn-in (about 6 % of pixels lit)
- Fonts pre-rendered for both 416 px (43 mm) and 454 px (47 mm) screens

To change the congress dates, edit the constants `CON_YEAR` / `CON_MONTH` / `CON_DAY` / `CON_DAYS` in `source/ChaosFaceView.mc`.

## Building
1. Install Visual Studio Code and the **Monkey C** extension (by Garmin).
2. Install the **Connect IQ SDK Manager** from developer.garmin.com/connect-iq/sdk and use it to download the current SDK and your watch's device files.
3. In VS Code: `Ctrl/Cmd+Shift+P` → **Monkey C: Verify Installation**, then **Monkey C: Generate a Developer Key**. The key is not part of this repository; every developer signs with their own (`developer_key` is git-ignored).
4. Open this folder → **Monkey C: Edit Products** → tick your watch. The manifest currently targets only the fēnix 9 Pro 43 mm.
5. To test: **Run → Run Without Debugging** launches the simulator.
6. For your watch: **Monkey C: Build for Device** produces a `.prg` file.

## Installing on the watch
Connect the watch via USB (on a Mac use "OpenMTP" or "Android File Transfer"), copy the `.prg` into `GARMIN/APPS/`, and disconnect. Then select it under watch faces.

## License
The source code is released under the [MIT License](LICENSE).

Bundled third-party assets:
- **Hack** font: MIT / Bitstream Vera License, © Source Foundry Authors. See [licenses/Hack-LICENSE.md](licenses/Hack-LICENSE.md)
- **Jersey 10** font: SIL Open Font License 1.1, © The Soft Type Project Authors. See [licenses/Jersey10-OFL.txt](licenses/Jersey10-OFL.txt)
- **Colors, icons, Lucky Cat and motto**: from the CCC's 40C3 style guide. All rights remain with their respective owners; they are not covered by this repository's MIT license.
