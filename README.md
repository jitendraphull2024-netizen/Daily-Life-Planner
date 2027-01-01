# GlowUp

An iPhone app for workouts, food, one good idea a day, and alarms with a sense of humour. It runs fully offline. SwiftUI, iOS 26 or later, no accounts, no analytics, no third-party code.

<p>
<img src="../../raw/glowup-output/1-today.png" width="24%" alt="Today, Sunset theme"> <img src="../../raw/glowup-output/t-ladakh.png" width="24%" alt="Ladakh theme"> <img src="../../raw/glowup-output/t-holi.png" width="24%" alt="Holi theme"> <img src="../../raw/glowup-output/t-stealth.png" width="24%" alt="Stealth theme">
</p>

## Install

Apple decides how long an app stays signed, and no app can change that. Pick one route.

| | Free Apple Account | Apple Developer Program, $99 a year |
|---|---|---|
| USB cable | Once, for the first setup | Never |
| Updates | Over Wi-Fi, inside SideStore | Tap a web link |
| Keeps working for | 7 days, renewed by SideStore over Wi-Fi | 12 months per signing |
| Ready now | Yes | Needs your account and signing set up first |

### Free route, step by step

You do this once.

1. **Computer:** `sudo apt install usbmuxd`, then get iloader from https://github.com/nab138/iloader.
2. **iPhone:** install **LocalDevVPN** from the App Store. Your iPhone needs a passcode.
3. **Connect by USB.** Tap Trust, open iloader, sign in with your Apple Account, install **SideStore (Stable)**.
4. **iPhone:** Settings > General > VPN & Device Management > trust your account. Then Settings > Privacy & Security > Developer Mode > On.
5. **Open SideStore** with LocalDevVPN connected. Sign in with the same Apple Account and tap the **7 DAYS** counter once.
6. **Unplug the cable.** In SideStore, go to Sources, tap +, and paste:

   ```
   https://raw.githubusercontent.com/jitendraphull2024-netizen/Daily-Life-Planner/glowup-output/apps.json
   ```

7. Install **GlowUp** from that source. If SideStore asks about app extensions, keep them: that's the widgets.

From then on new versions appear in SideStore by themselves, without a cable.

**The weekly renewal.** SideStore tries to renew in the background when Wi-Fi and LocalDevVPN are on. iOS doesn't promise when that runs, so look at the counter once a week and tap **Refresh All** if it's low. If it runs out, GlowUp won't open until you refresh. Your data stays.

**Never delete the app to fix something.** That deletes your data. Save a backup first: Today > clock icon > Backup.

### Paid route

With a developer account the app can be signed for your iPhone and installed by tapping a link on any https site. Signing has to be redone once a year. This isn't set up in the repo yet.

### Use your own web space (FTP)

iPhones only install from an `https://` address, but you can fill that address over FTP:

```bash
# ~/.netrc holds the login:  machine ftp.example.com login NAME password SECRET
./upload-ftp.sh ftp://ftp.example.com/public_html/glowup https://example.com/glowup
```

Then use `https://example.com/glowup/apps.json` as the source in step 6. Do this if you make the repo private, because GitHub's address stops working then.

## Using the app

| Tab | What's there |
|---|---|
| **Today** | Next workout, water, your week, today's idea, the monthly challenge. Palette icon: themes. Clock icon: alarms and settings |
| **Train** | Four phases from home cardio to strength, six short side quests, every move animated |
| **Fuel** | A plate for the day and a protein count |
| **Learn** | One five-minute lesson a day, the library, style tips, life hacks, fresh content |
| **Me** | Measurements, photos, weekly review, widget previews |

**First day:** open an alarm and tap **Test this alarm**. Keep your usual alarm until you've heard it ring.

**Themes:** Sunset, Stealth, Monsoon, Holi, Ladakh and Track day. Widgets follow along. Stealth is true black, which uses the least power on OLED screens.

**Widgets:** hold an empty spot on the Home Screen > Edit > Add Widget > GlowUp.

| Widget | Sizes |
|---|---|
| Dashboard | Small, medium, large, extra large (iOS 27), Lock Screen |
| Today's idea | Small, medium, large, Lock Screen |
| Your week | Small, medium, Lock Screen |
| Water (tap to add a glass) | Small, medium, Lock Screen |

**Apple Health:** use Apple's Shortcuts app to pass your steps or weight to GlowUp's *Log steps* and *Log weight* actions.

## Online only when you say so

The app goes online in one case: you press **Get fresh content** (Learn > Fresh, or in settings). It fetches everything at once and gives up after ten seconds:

- new lessons, meals, jokes and tips from this repo
- research headlines from ScienceDaily (links only)
- new self-help books from Open Library

Tapping a headline opens it in Safari. Nothing else uses the network.

**To publish new content:** edit `tools/lessons.txt` and `tools/examples.txt` (same line order) or `tools/build_content.py`, raise `version` there, run `python3 tools/build_content.py`, commit and push. Press the button on the phone. No reinstall. Lessons are short summaries in our own words with credit, so don't paste book text in.

## Battery and storage

- No background tasks, no location, no network in the background.
- Animations run at 30 frames a second, 15 in Low Power Mode, and the Today trainer rests after 12 seconds. Tap to replay.
- Theme scenery is drawn once, not animated.
- Widgets are planned a day ahead and redraw only when something changes.
- Notifications and alarms repeat inside iOS, so the app doesn't need to run.
- Themes, demos and icons are drawn in code. Progress photos are saved small, as HEIC.
- `size.txt` on the [`glowup-output`](../../tree/glowup-output) branch lists the size of the current build.

## Troubleshooting

| Problem | Try |
|---|---|
| App won't open after a week | Connect LocalDevVPN, SideStore > My Apps > Refresh All |
| SideStore errors on iOS 26.4 or later | Reinstall SideStore with the current iloader |
| Update doesn't show up | Pull down on SideStore's Sources page. GitHub can take five minutes |
| Widget says to open GlowUp | Open the app once. If it stays, reinstall from the source and keep app extensions |
| No extra-large size | It needs iOS 27 |
| No alarm sound | Settings > Apps > GlowUp > allow alarms, then test it |

## For developers

Every push to `main` is built and tested on a GitHub Mac. Good builds land on `glowup-output`, failed ones on `glowup-failed` with `errors.txt`.

| Path | What |
|---|---|
| `App/Engine.swift` | Plan, scaling, streaks, food targets, reminders (pure logic) |
| `App/Store.swift` | Saved state and the content button |
| `App/Looks.swift`, `Shared/Palette.swift` | Themes and scenery |
| `App/Reminders.swift` | Notifications and AlarmKit |
| `Shared/`, `Widget/` | Widget faces, shared with the in-app previews |
| `tools/` | Scripts that generate content, poses, icon and sounds |
| `Tests/` | Unit tests |
