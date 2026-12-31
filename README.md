# GlowUp

Offline-first iOS app: workouts, food, a daily lesson, and funny alarms. SwiftUI, iOS 26, no accounts, no analytics, no third-party code.

<p>
<img src="../../raw/glowup-output/1-today-morning.png" width="24%" alt="Today screen in the morning"> <img src="../../raw/glowup-output/1-today-night.png" width="24%" alt="Today screen at night"> <img src="../../raw/glowup-output/2-player.png" width="24%" alt="Workout timer"> <img src="../../raw/glowup-output/1-learn.png" width="24%" alt="Daily lesson">
</p>

The sky follows the real time of day, the V fills as you finish a phase, and in a workout the whole screen is the timer.

## 1. Get the app file

Every push to `main` is built and tested on a GitHub Mac. The result lands on the [`glowup-output`](../../tree/glowup-output) branch:

- [`GlowUp.ipa`](../../blob/glowup-output/GlowUp.ipa): the app. Open it and choose **Download raw file**.
- `*.png`: screenshots from the simulator.
- `tests.txt` or, if a build failed, `errors.txt`.

To build again without changing code: **Actions > Build > Run workflow**.

## 2. Install on the iPhone

1. On the computer: `sudo apt install usbmuxd`, then get iloader from its official page, https://github.com/nab138/iloader (or iloader.app).
2. On the iPhone: install **LocalDevVPN** from the App Store. A passcode must be set.
3. Connect the iPhone by USB, tap Trust, open iloader, sign in with your Apple Account, and install **SideStore (Stable)**.
4. iPhone: Settings > General > VPN & Device Management > trust your account. Then Settings > Privacy & Security > Developer Mode > On. It restarts.
5. Connect LocalDevVPN, open SideStore, sign in with the same Apple Account, and tap the **7 DAYS** counter once.
6. Put `GlowUp.ipa` in the iPhone's Files app. In SideStore: My Apps > + > choose it.

## 3. The 7-day limit

Apple's free signing expires after 7 days. SideStore renews it on the phone, by itself when Wi-Fi and LocalDevVPN are on, but iOS doesn't guarantee background timing. Once a week, glance at the counter and tap Refresh All if it's low. If it expires, the app won't open until refreshed; your data stays. Don't delete the app, because that deletes the data. Save a backup in Alarms and settings.

If you later pay for the Apple Developer Program, sign the same IPA with that account.

## 4. Fresh content

| What | Where it comes from | Needs setup? |
|---|---|---|
| A new lesson every day | 92 built-in lessons from 64 books and sources, offline | No |
| Research headlines | Learn > Fresh > **Get fresh content** (ScienceDaily, links only) | No |
| New self-help books | Same button (Open Library catalogue) | No |
| New lessons, meals, jokes, tips | Your own content file, checked every 30 days and by the same button | Yes, below |

To switch on the last row, run this once on a computer, then commit the changed `project.yml` and push:

```bash
./publish-content.sh
```

It puts `content.json` in an unlisted GitHub gist (anyone with the link can read it) and writes that address into the app. To send new content to your phone later: add lines to `tools/lessons.txt` and `tools/examples.txt` (same line order) or `tools/build_content.py`, raise `version` in `tools/build_content.py`, then run `./publish-content.sh` again. No rebuild or reinstall needed.

Lessons are short summaries in our own words with credit to the author. Keep it that way: don't paste book text in.

## 5. Widget and Apple Health

- **Widget:** open GlowUp once, then long-press the Home Screen > Edit > Add Widget > GlowUp. It uses a second App ID on your Apple Account. If SideStore asks to remove app extensions, keep them.
- **Health, through Apple's Shortcuts app:** Automation > + > Time of Day > daily, Run Immediately. Add *Find Health Samples* (Steps, today), *Calculate Statistics* (Sum), then GlowUp *Log steps*. For weight: *Find Health Samples* (Weight, latest 1), then GlowUp *Log weight*. GlowUp never asks for Health access itself, because sources disagree on whether free signing allows it.

## Troubleshooting

| Problem | Try |
|---|---|
| iPhone not found | Unlock it, tap Trust, then `systemctl status usbmuxd` |
| App won't open after a week | Connect LocalDevVPN, SideStore > Refresh All |
| SideStore VPN errors on iOS 26.4 or later | Reinstall SideStore with the current iloader |
| No alarm sound | Settings > Apps > GlowUp > allow alarms, then use Test this alarm |

## Layout

| Path | What |
|---|---|
| `App/Engine.swift` | Plan, scaling, streaks, food targets, reminder schedule (pure logic) |
| `App/Reminders.swift` | Notifications and AlarmKit alarms |
| `App/Learn.swift`, `App/Lessons.swift` | Daily lessons, audio, weekly review, live headlines, Siri and Shortcuts |
| `Widget/`, `Shared/` | Home and Lock Screen widget |
| `App/Store.swift` | Saved state and content updates |
| `tools/` | Scripts that generate content, poses, icon and sounds |
| `Tests/` | Unit tests |
