<img src="https://raw.githubusercontent.com/Alec-Vitalievich/Focus-Study/gh-pages/screen0.png" width="215" align="right" alt="Benkyo Buddy home">

# Benkyo Buddy

**iPhone and iPad · iOS 17+ · SwiftUI**

Make a hand-drawn buddy, walk through town to a study spot, pick a seat and focus. Coins you earn furnish your own little room.

Benkyo Buddy was called Petal Study before 2.0.0. It updates the same app and keeps everything saved in it.

[Interactive preview](https://alec-vitalievich.github.io/Focus-Study/#preview) · [BariStore](https://alec-vitalievich.github.io/Focus-Study/#install) · [Download IPA](https://github.com/Alec-Vitalievich/Focus-Study/releases/latest/download/PetalStudy.ipa) · [Source ZIP](https://github.com/Alec-Vitalievich/Focus-Study/archive/refs/heads/main.zip)

## Install

Open the [installation page](https://alec-vitalievich.github.io/Focus-Study/#install) in Safari and tap **Open in BariStore**. Alternatively, paste the [source URL](https://raw.githubusercontent.com/Alec-Vitalievich/Focus-Study/gh-pages/source.json) into BariStore under **Featured → Sources**.

The IPA is unsigned and needs a compatible signing tool. To build the unsigned package yourself, run `./BUILD-IPA.command` on a Mac with Xcode. The file appears in `IPA-Output/`.

The downloadable build supports local study sessions and the Lock Screen timer. The timer comes from an app extension, so it needs the app installed directly. Inside LiveContainer the rest of the app works without it. Screen Time blocking and iCloud study circles require a separately signed Xcode build with Apple capabilities, so the download leaves those buttons out.

<br clear="right">

Benkyo Buddy is a native SwiftUI timer for iPhone and iPad, with a customizable study room, character, shop, journal and private study circles. The minimum deployment target is iOS or iPadOS 17. The Xcode project includes the main app, a Device Activity Monitor extension, a Lock Screen timer extension and a UI test target. There are no third-party dependencies.

## Run on a simulator

1. Open [PetalStudy.xcodeproj](PetalStudy.xcodeproj) in Xcode. Use the **PetalStudy** scheme.
2. Choose an installed iPhone or iPad simulator and press **⌘R**. The app is designed for portrait on iPhone and both orientations on iPad.
3. Tap **Maths** to select or create a colored task. Tap the timer digits to choose any whole minute from 1 through 240. The plus and minus controls make quick changes. Focus and break durations are remembered separately.
4. Tap **Start focus**. The timer shrinks to a strip so the room fills the screen. Tap your buddy to say hello. Pause, resume or stop early as needed. A completed session offers a break, and a completed break offers a focus session. The first session offers a notification for when time is up. You can change this under the gear. **Once** beside the task sets up to six rounds, which follow each other with breaks in between, also while the app is closed. When a session ends, you can write down where to start next time, and your buddy reminds you.
5. Tap the portrait with the pencil to change your buddy: face, eyes, 13 hairstyles, bangs, any hair, eye or skin color, dipped ends, ribbons and clothes that can be dyed. Pupils sit together unless you choose another look, and **Looking around** makes the eyes wander. On iPhone, the app icon can change to the closest match among the 480 that come with the app.
6. **Town** is a map. Tap a street or a building and your buddy walks there. **Go in** at a door to study in that place. In a room, tap **Sit** to take a free seat, and tap people, cats and other things to see what they do. Drag to look around and pinch to zoom. The people live in the app and move every two hours.
   The sofa button in **My Room** opens the decorator. Drag anything to move it, or tap it to change its color, flip it, sit there or put it away. Small things stay on the table they are dropped on. **Floor** has seven floors and the rugs, and **Walls** has the wall color and things to hang. In the **Shop**, tap furniture to see it in your own room and try its colors before you buy it. **Shop** also sells treats, which your buddy has during breaks and can share.
   **Journal** shows week and month totals, days, and subject breakdowns. Use the date controls to review older periods. Tap a bar to inspect that day.
7. **Set a daily goal** in the **Journal** if you'd like one, from 15 minutes to 4 hours. It is off until you choose it. Today's progress then appears on the home screen, and the Journal shows your current and best streaks and ticks the days that met the goal.
8. **Appearance** under the gear switches between light and dark. Automatic follows the device. In dark mode the rooms are dimmed to an evening light. The choice stays on each device and isn't part of a backup.
9. **Colour**, **Font** and **Text size** are also under the gear. Choose one of seven colours or your own. The app works out the other shades and keeps their contrast. Breaks stay green unless green is your colour, and the painted rooms keep their own colours. These choices also stay on each device.
10. **Seasonal sets** in the **Shop** have two items for your room, an outfit and something to wear on your head for each season. A set is 25% off in its own season, which follows your region. Own a whole set to choose what floats by in your room. Meeting your daily goal several days in a row earns gifts, which you open in the **Journal**.
11. **Timer on the Lock Screen** under the gear shows a running session on the Lock Screen and in the Dynamic Island. **Keep the screen on** stops the phone from locking while a timer runs in the app.
12. **Exams and due dates** in the **Journal** count down the days. The next one shows on the home screen.
13. **A quiet phone** under the gear explains how to silence other apps while you study. The app adds a **Start Studying** action to Apple’s Shortcuts app, which returns the time the timer ends, so a shortcut can turn on a Focus until then.

The initial balance is 120 coins. Each 30 seconds of study earns a coin. With Screen Time blocking active, each 20 seconds earns a coin. The live count is credited when the session is saved. Fractional credit rolls into the next session. Paused time and breaks do not count. The daily goal counts finished focus time only and doesn't earn coins. Each day keeps the goal it had, so changing the goal doesn't affect earlier days. A new goal counts from today, but if today's goal is already met, raising it or turning it off starts tomorrow. Today never breaks a streak before it ends. **Turn on automatic backups** under the gear keeps the last seven days of copies in a folder you choose, such as one in iCloud Drive. **Save a backup** writes your room, coins, tasks, daily goal and journal to a file. **Restore a backup** opens it on another device and replaces what is there. The app stores tasks, inventory, room, timer state and focus intervals locally in Application Support. It uses the device calendar for reports, including sessions that cross midnight. Reopening an expired timer saves it once at its scheduled end.

## Configure your Apple developer account

The default bundle identifier in [Petal.xcconfig](Petal.xcconfig) is a development placeholder. No signing credentials are supplied. For a device build, set `PETAL_ID` to a unique reverse-domain identifier and `DEVELOPMENT_TEAM` to your Apple Developer team ID. Select automatic signing for the app, **PetalMonitor** and **PetalTimer**. Confirm the identifiers in Signing & Capabilities. An identifier change creates a separate installation and local data store.

| Target | Bundle identifier | Capabilities |
| --- | --- | --- |
| PetalStudy | `$(PETAL_ID)` | Family Controls, App Groups, iCloud with CloudKit, Push Notifications |
| PetalMonitor | `$(PETAL_ID).Monitor` | Family Controls, App Groups |
| PetalTimer | `$(PETAL_ID).Timer` | None |

PetalStudy and PetalMonitor use the app group `group.$(PETAL_ID)`. The app uses `iCloud.$(PETAL_ID)` as its default CloudKit container. Create these in Xcode under the selected team and ensure the same values are in the generated provisioning profiles. Variables in this table refer to the expanded setting, for example `group.studio.petalstudy.PetalStudy` with the original identifier.

### Screen Time on a physical device

Tap **App block**, approve individual access, choose apps, categories or websites and tap **Use app block**. Benkyo Buddy stores opaque Apple selection tokens on the device. If authorization or scheduling fails, the protected timer does not start. Pausing clears the shield. Resuming schedules it again. Keep Benkyo Buddy out of any blocked category where possible.

The extension uses a nonrepeating schedule and a per-session identifier to clear the named settings store when iOS delivers the interval end. The app also clears the store at stop, pause or expiration. For intervals shorter than Apple's 15-minute monitoring minimum, the schedule starts in the past and retains the actual deadline. Device Activity callbacks depend on device use. See [Apple's schedule behavior](https://developer.apple.com/documentation/deviceactivity/deviceactivityschedule/nextinterval) and [minimum interval](https://developer.apple.com/documentation/deviceactivity/deviceactivitycenter/monitoringerror/intervaltooshort).

Verify on real hardware with a short session, a session of at least 15 minutes, a pause and resume, a locked screen, a force-quit and an early stop. Check the shield disappears after expiry and never appears for breaks. Check a protected minute earns 3 coins. Before TestFlight or App Store distribution, request [Family Controls distribution approval](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement) for **both** bundle IDs.

### Friends and shared focus

Configure the container as described in [Apple's CloudKit guide](https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app). Use two distinct iCloud accounts with iCloud Drive enabled, the same CloudKit container and the same environment.

1. On device A, choose **Friends → Add friend**. Use the system iCloud sharing sheet to send a private invitation. Send a separate invitation per friend if you want separate circles.
2. On device B, open the invite and choose **Join circle**. Each circle shares display names, character choices, weekly and monthly totals and the live study location and finish time. Invite only people you trust. CloudKit participants have read and write access within that circle. Raw study history, task names, blocked apps and balances stay local.
3. Start focus on A. Open **Friends** on B. It refreshes about every 15 seconds while open. Choose **Join focus**. B uses its own task and app block choices and joins the location and remaining time on A. Pauses and early stops are independent. Each participant earns credit only for their own time.
4. Reopen the app after an unattended session to post the finished total. Verify each device shows the other’s new totals. Test **Leave** to end sharing. An owner leaving removes that circle for everyone.

The app uses a private CloudKit zone per circle with an invite-only zone share. It writes a `StudyCircle` record called `progress` with a `cards` Bytes field. Development creates the schema on first use. Deploy the schema to production in CloudKit Console before distribution. See [Apple's sharing guide](https://developer.apple.com/documentation/cloudkit/sharing-cloudkit-data-with-other-icloud-users). Device history is local to each installation. Use one device per participant for consistent shared totals.

## Verification

The UI tests run from **Product → Test** in Xcode using isolated preview state. The iPad test checks rotation and break controls. The remaining flows exercise timer changes, pause and resume, early stop, automatic rewards, tasks, walking through town, seats and people, character editing, the matching icon, purchases, room decoration, treats, the journal, the daily goal and dark mode. CloudKit and Screen Time still need the account and hardware checks above.

The standalone logic checks run from this directory on a Mac with Swift installed.

```sh
swiftc App/AppLook.swift App/Domain.swift App/Look.swift App/World.swift App/BackupLog.swift Tests/BackupTests.swift Tests/WorldTests.swift Tests/StudyTests.swift -o /tmp/benkyo-buddy-tests
/tmp/benkyo-buddy-tests
```

[Preview](Preview) contains simulator screenshots. Alternate outfits, room items and journal amounts in previews are examples. A new installation has no fabricated study history or friends. See [Artwork.md](Artwork.md) for how the pictures are made.

## Automatic releases

Push a higher three-part `CFBundleShortVersionString` and a higher integer `CFBundleVersion` in `App/Info.plist` to `main`. For example, after 1.0.0 (1), use 1.0.1 (2). Update the same two keys in `Monitor/Info.plist` and `Timer/Info.plist` in that commit. The commit subject becomes the release note.

[Publish to BariStore](https://github.com/Alec-Vitalievich/Focus-Study/actions/workflows/baristore.yml) runs the logic tests, builds an unsigned device IPA and checks its contents. For a new version it creates the GitHub release, downloads and verifies the published file, then prepends the version to the existing BariStore feed. Subscribers keep the same source URL. An unchanged version only runs checks. You can also run the workflow manually on main.
