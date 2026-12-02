# 40C3 Model Citizen – Garmin Watch Face

Hacky Terminal-Watchface im 40C3-Styleguide (Jersey 10 + Hack). Alles in **einer** Farbe aus der 40C3-Palette, einstellbar in der Garmin-Connect-/Connect-IQ-App unter den Einstellungen des Zifferblatts (11 Farben).

## Features
- Große Uhrzeit nur in Hex (24h, z. B. `17:2A` = 23:42) in Jersey 10 (Key Color 0) mit Glow
- Shell-Prompt `modelcitizen@40c3:~$` mit blinkendem Cursor
- Lucky Cat aus dem Styleguide, winkt jede Sekunde
- Icons und Katze liegen als Glyph-Schriften vor und werden deshalb zur Laufzeit in der gewählten Farbe gezeichnet
- Datum (deutsch)
- Schritte (Icon_Boot) und Uhrzeit des nächsten Kalendertermins vom Handy (Funkeln-Icon; Garmin liefert keinen Titel, Tippen auf die Zeile öffnet den Kalender der Uhr)
- Rotierende Fußzeile (wechselt jede Minute):
  - Countdown `T-30d -> 40C3 Hamburg`, während des Congress `DAY 2/4 // be excellent`
  - 6-2-1-Regel: `6h sleep|2 meals|1 shower`
  - `drink water, not only mate`
- Statuszeile mit Styleguide-Icons: Akku (Icon_USB), Bluetooth (Icon_Bitspider), Benachrichtigungen (Chaospost)
- AMOLED-Always-on: nur Uhrzeit, gedimmt, verschiebt sich jede Minute (Einbrennschutz, ca. 6 % leuchtende Pixel)
- Schriften für 416 px (43 mm) und 454 px (47 mm) jeweils passend gerendert

Congress-Datum anpassen: Konstanten `CON_YEAR/CON_MONTH/CON_DAY` in `source/ChaosFaceView.mc`.

## Bauen
1. Visual Studio Code installieren, dann die Erweiterung **Monkey C** (von Garmin).
2. Das **Connect IQ SDK Manager** von developer.garmin.com/connect-iq/sdk installieren, darin das aktuelle SDK und deine Uhr (z. B. fēnix 9) herunterladen.
3. In VS Code: `Strg/Cmd+Shift+P` → **Monkey C: Verify Installation**, danach **Monkey C: Generate a Developer Key**.
4. Diesen Ordner öffnen → **Monkey C: Edit Products** → deine Uhr anhaken (die fēnix-8-Einträge im Manifest kannst du entfernen).
5. Testen: **Run → Run Without Debugging** startet den Simulator.
6. Für die Uhr: **Monkey C: Build for Device** → erzeugt eine `.prg`-Datei.

## Auf die Uhr bringen
Uhr per USB verbinden (Mac: „OpenMTP“ oder „Android File Transfer“), die `.prg` nach `GARMIN/APPS/` kopieren, Uhr trennen. Danach unter Zifferblätter auswählen.

## Lizenzen
- Hack: MIT / Bitstream Vera License (source-foundry/Hack)
- Jersey 10: SIL Open Font License 1.1 (The Soft Type Project Authors)
- Farben & Motto: 40C3 Styleguide des CCC
