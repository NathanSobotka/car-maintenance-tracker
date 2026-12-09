# Design: Option A, Dashboard cards

This is the visual and layout guide for the app, based on mockup A. The mockups were static pictures, so everything here is a starting point to build from, not a final spec.

## Principles

1. **Cards on a quiet background.** Every group of information sits in a white card on a pale grey page.
2. **Status at a glance.** Colored chips and progress bars tell you what needs attention without reading.
3. **One main action per screen.** A blue filled button is the main action. Everything else is quieter.
4. **No shadows, thin borders.** Cards are separated by a 1px border, not by depth.
5. **Big tap targets.** Anything tappable is at least 44 by 44.

## Color

| Token | Hex | Used for |
| --- | --- | --- |
| background | #F4F6FA | Screen background |
| surface | #FFFFFF | Cards, tab bar, list containers |
| border | #E2E8F0 | Card borders, dividers, empty progress track |
| text | #0F172A | Main text |
| textMuted | #475569 | Secondary text, labels, captions |
| primary | #2563EB | Main buttons, info dots, normal progress fill |
| primaryText | #1D4ED8 | Active tab label, text links |
| primarySoft | #E0E7FF | Soft button background (for example Add car) |
| primarySoftText | #1E3A8A | Text on the soft button |
| outline | #CBD5E1 | Border of secondary buttons and tab underline |
| warningFill | #D97706 | Progress bar and dot for something due soon |
| warningBg | #FEF3C7 | Due soon chip background |
| warningText | #92400E | Due soon chip text |
| successBg | #DCFCE7 | All caught up chip background |
| successText | #166534 | All caught up chip text |
| dangerBg | #FEE2E2 | Overdue chip background (planned) |
| dangerText | #991B1B | Overdue chip text (planned) |

All text and background pairs above meet the 4.5 to 1 contrast target. Do not put warningFill text on white, it is too light. Use warningText instead.

## Typography

Font family: Inter.

| Style | Size | Weight | Color | Used for |
| --- | --- | --- | --- | --- |
| screenTitle | 30 | 700 | text | Garage |
| detailTitle | 24 | 700 | text | Vehicle name on the detail screen |
| sectionTitle | 18 | 700 | text | Coming up |
| cardTitle | 20 | 700 | text | Vehicle name on the main card |
| cardTitleSmall | 17 | 700 | text | Vehicle name on the second card |
| rowTitle | 15 to 16 | 600 | text | List item names |
| body | 14 to 15 | 400 | textMuted | Mileage, secondary lines |
| caption | 12 to 13 | 400 | textMuted | Dates, small labels |
| chip | 13 | 600 | by status | Status chips |
| statValue | 18 | 700 | text | Numbers in the stat tiles |
| button | 15 to 16 | 600 or 700 | by button | All buttons |
| tabLabel | 13 | 500, 700 when active | textMuted or primaryText | Bottom bar |

## Spacing and shape

| Thing | Value |
| --- | --- |
| Screen padding | 20 left and right, 28 on top |
| Gap between cards | 10 to 12 |
| Space above a section title | 24 |
| Hero card radius | 20 |
| List card radius | 16 |
| Stat tile radius | 14 |
| Card inner padding | 20 for the hero card, 14 to 16 for the others |
| Chip radius | 12 |
| Card button radius | 12 |
| Main floating button | Full width, height 52, radius 26 |
| Bottom tab bar | Height 72, 1px top border |
| Minimum tap target | 44 by 44 |

## Components

Build each of these as one reusable Flutter widget.

- **VehicleHeroCard.** Name, mileage, a status chip, a progress bar with a caption under it, and two buttons (Update mileage filled, Log service outlined). Shows the vehicle with the most urgent reminder.
- **VehicleCompactCard.** Name and mileage on the left, status chip on the right. Used for every other vehicle.
- **StatusChip.** Rounded label with a background and text color from the status. Statuses: dueSoon, allCaughtUp, overdue.
- **StatusProgressBar.** 10px tall bar with a rounded track. Fill color follows the status.
- **ReminderRow.** A small colored dot, the service name with the vehicle name under it, and the due value on the right (miles or date). Rows sit inside one white list card, divided by 1px lines.
- **SectionTitle.** The 18px bold heading above a list.
- **StatTile.** Value on top, small label below. Three sit in a row on the detail screen.
- **SegmentedTabs.** Three equal tabs with a 3px blue underline on the active one.
- **ServiceRecordCard.** Service name, date and mileage under it, cost on the right.
- **PrimaryButton, OutlineButton, SoftButton.** Filled blue, bordered white, and pale blue.
- **AppBottomBar.** Four tabs: Garage, Reminders, History, Settings.

## Screens

### 1. Home (Garage)

Top to bottom:
1. Title "Garage" with a soft "Add car" button on the right. A line underneath says how many vehicles and reminders there are.
2. VehicleHeroCard for the vehicle with the most urgent reminder.
3. VehicleCompactCard for each other vehicle.
4. Section "Coming up" with a ReminderRow list across all vehicles, sorted by urgency.
5. Bottom bar with Garage active.

Data: Vehicles (nickname, year, make, model, trim, current mileage), Reminders (service type, due date, due mileage, completed), ServiceRecords (last service mileage for the progress bar).

### 2. Vehicle detail

Top to bottom:
1. A "Back to garage" link and the full vehicle name.
2. Three StatTiles: Miles, Spent this year, Services.
3. SegmentedTabs: History, Reminders, Details.
4. History tab: a ServiceRecordCard list, newest first.
5. A full width "Add service" button above the bottom bar.

Data: Vehicles, ServiceRecords (sum of costs for the current year, count), Reminders for the Reminders tab.

## Status rules

These are suggestions for the first version.

- **Due soon:** a reminder is due within 500 miles or within 30 days. Warning colors.
- **Overdue:** past its due mileage or due date. Danger colors.
- **Normal:** anything further out. Blue dot, no chip.
- **All caught up:** the vehicle has no due soon or overdue reminders. Success chip.
- **Progress bar:** miles since the last matching service divided by the repeat interval, capped at 100 percent. If a reminder has no repeat interval, hide the bar.
- **Hero card choice:** the vehicle with an overdue reminder, otherwise the one with the nearest due soon reminder, otherwise the one used most recently.

## Empty and edge states

- **No vehicles:** a centered card that says "Add your first car" with a filled button.
- **No reminders on a vehicle:** the hero card shows an All caught up chip and no bar.
- **No service records:** the History tab shows a short message and the Add service button.
- **Long names:** vehicle names wrap to two lines, they are never cut off.
- **Large text sizes:** cards grow in height. Never give a card a fixed height.

## Screens still to design

These were not in the mockups. Keep the same cards, colors and buttons.

1. **Add vehicle.** Pick make, then model, then trim from the catalog, with a "My car is not listed" option that shows typed fields. Then year, nickname, mileage and an optional VIN.
2. **Update mileage.** A small bottom sheet with one number field.
3. **Add service.** Type, date, mileage, cost, notes, photo.
4. **Add reminder.** Service type, due by date, miles, or both, plus an optional repeat.
5. **Reminders tab.** All reminders grouped by vehicle or by urgency.
6. **History tab.** All service records across vehicles with a filter.
7. **Settings.** Units (miles or kilometers), notification preferences, export, and the Mileage tracking section described below.
8. **Trips list.** Recent trips with distance and date (Bluetooth tracking).

## Flutter notes

- Build a single AppTheme class that holds the color and text style tokens above, and use it through ThemeData instead of hardcoding hex values in widgets.
- Inter can come from the google_fonts package or be bundled as a font asset. Bundling works offline from the first launch, so it is the safer choice for this app.
- Use NavigationBar for the bottom bar, Card with a 1px border and zero elevation for cards, and FilledButton, OutlinedButton and FilledButton.tonal for the three button styles.
- Keep the home screen scrollable with the bottom bar fixed. The mockups showed it all fitting on one screen, but real data will not.
- Add semantic labels on every icon only button, and do not rely on color alone for status. The chip text says the status in words.

## Mileage tracking and reminders

Status: planned, not built yet.

Bluetooth tracking is the main way the app keeps mileage current. Manual mileage entries and the date estimates are the fail safe, used when tracking misses a trip, the phone was left behind, or tracking is switched off.

### The problem

A phone does not know how far the car has driven, so a reminder like "oil change at 51,000 miles" cannot fire on its own. The app has to know the mileage, or estimate it. This is the plan for both.

### Fail safe: manual mileage and date estimates

1. **Save every mileage entry with its date.** Entries come from the Update mileage sheet and from every logged service.
2. **Learn how much the car is driven.** Example: 47,500 mi on Apr 1 and 48,250 mi on May 1 is 750 miles in 30 days, about 25 miles a day. Use the entries from roughly the last 90 days, and need at least two entries that are at least 7 days apart. Until then, show no estimate.
3. **Turn a mileage reminder into an estimated date.** Example: due at 51,000 mi, current 48,250 mi, so 2,750 miles left. 2,750 divided by 25 is 110 days, which gives about Aug 19.
4. **Schedule a normal date notification** a week or two before the estimated date. The wording says it is an estimate, for example "Oil change is probably due soon, around 51,000 miles".
5. **Recalculate on every update.** A new mileage entry changes the daily average, moves the estimated date, and reschedules the notification.
6. **Nudge for fresh mileage.** A monthly notification asks "Update your mileage?" and opens the Update mileage sheet. The user can turn it off in Settings.

### Main method: automatic trip tracking over Bluetooth

The app measures distance only while the phone is connected to the car's Bluetooth, then adds it to the estimated mileage.

1. **One time setup:** in Settings, pick the car's Bluetooth name from the paired devices and link it to a vehicle. A second car gets its own Bluetooth name, so the app knows which car is being driven without asking.
2. **When the phone connects:** a background service starts and measures distance with GPS.
3. **When the phone disconnects:** the trip ends, its distance is saved as a trip, and the vehicle's estimated mileage goes up.
4. **Feeds the date estimates:** trip miles keep the estimated mileage current, so the date estimates stay accurate without manual entries. If trips stop arriving, the fail safe takes over and asks for a manual reading.

Decisions and limits:
- **This app is for personal use on one phone,** so it does not need to go through Google Play's review of background location. If that changes, the review needs planning first.
- **GPS is not the odometer.** It can read 1 to 3 percent off. On a 30 mile day that is 0.3 to 0.9 miles, and over 5,000 miles it can add up to about 150 miles of error.
- **Self correction.** Whenever the user types in the real odometer reading, the app compares it with its own count and learns a correction factor, for example "I count about 0.3 percent low". The factor applies to future trips and is limited to a small range so one bad entry cannot wreck it.
- **Labeling.** Any mileage that comes from trips is shown as "estimated" in the interface, and the hero card and Vehicle detail stat tile use an "est." tag until the user confirms a real reading.
- **The Android native part.** Car stereos connect over regular Bluetooth, not Bluetooth Low Energy, so catching connect and disconnect events needs a small piece of Android code (Kotlin) connected to the Flutter app, instead of one of the common Flutter Bluetooth packages. Check the current options before building.
- **Samsung battery settings.** The app must be set to Unrestricted battery use or Samsung may stop tracking mid trip. Show a one time tip in the app that explains this.
- **Wrong phone problems.** A passenger's phone, or a phone left at home, gives wrong or missing trips. Trips can be edited or deleted in the app.

### Data model additions

| Table | New columns or purpose |
| --- | --- |
| MileageReadings (new) | vehicleId, mileage, readAt, source (manual, service, trip estimate) |
| Trips (new) | vehicleId, startedAt, endedAt, distanceMiles |
| Vehicles | bluetoothName, bluetoothAddress, trackingEnabled, gpsCalibration (starts at 1.0) |
| Reminders | estimatedDueDate (worked out from the daily average, replaced on every update) |

### Interface changes

- **Update mileage sheet:** one number field. Saving it adds a MileageReadings row and recalculates reminders.
- **Reminder rows and chips:** a mileage reminder also shows its estimated date, for example "750 mi, about Aug 19". Use the same Due soon rules as before, applied to the estimate.
- **Vehicle detail, Details tab:** shows the linked Bluetooth device, tracking on or off, and the current correction factor in plain words.
- **Settings:** a "Mileage tracking" section with the monthly nudge switch, the Bluetooth device picker, the tracking switch and the battery tip.
- **Trips list:** a simple list of recent trips with distance and date, each swipeable to delete.

### Open questions

- Is a monthly mileage nudge acceptable, or would it get ignored? If it would be ignored, photo of the odometer is the next idea to try.
- Should the app ask to confirm the estimated mileage after a few weeks of trips, for example "Is your odometer around 48,900?"

## Mockup reference

The mockup boards are named "A Home" and "A Vehicle detail" in the shared mockup canvas. The other options on that canvas (A2, A3, A4, B to I) are alternatives and are not part of this guide. A2 is the dark version of this design and A4 shows a tile grid layout, so they are good sources if you want a dark theme or a more compact home screen later.
