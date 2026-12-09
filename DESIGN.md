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
9. **Parking map.** Full screen map with the pin, time parked and a Directions button.
10. **Recalls.** List and detail for each recall.
11. **Maintenance schedule.** The editable list of intervals and its edit sheet.
12. **Backup and restore.** In Settings, with the last backup time.
13. **Specs review.** The grouped specs screen shown after adding a car.
14. **Receipt viewer.** Full screen photo with pinch to zoom.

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

## Planned features

Status: planned, not built yet. Each feature lists what it does, how it should work, what data it needs, and what is still uncertain.

### 1. Home screen widgets

Widgets show the most useful numbers without opening the app. The mockups are in the shared canvas under "Home screen widgets". They use a dark, monochrome look inspired by the reference screenshot, with a light version of each.

| Widget | Size | Shows |
| --- | --- | --- |
| Hero | 4 by 2 | Car picture, miles to the next service, the next reminder after it |
| Coming up | 4 by 2 | The next three reminders with a colored dot for urgency |
| Driven this week | 4 by 2 | Miles this week from Bluetooth trips, with a bar for each day |
| Oil ring | 2 by 2 | A ring for how much of the oil interval is used, and miles left |
| Parked car | 2 by 2 | A small map with the parking spot, time parked, distance away |
| Strip | 4 by 1 | Ring, the next service, and the next date |

How it should work:
- Each widget is set up for one vehicle. If there are two cars, you can add two widgets.
- Tapping a widget opens the app on that vehicle. Tapping the Parked car widget opens the parking map.
- Widgets refresh when something changes (a trip ends, mileage is updated, a service is logged) and on a timer in the background. Android limits how often widgets can refresh by timer, so do not promise live numbers.
- Widgets follow the phone's light or dark setting.
- Android widgets are built with native Android code, so Flutter needs a bridge to hand the data over. Check the current options (the home_widget package is one to look at) before building.

### 2. Recall checks

What it does: warns you when a safety recall exists for your car.

How it should work:
1. Use the free NHTSA recalls service. Look up recalls by make, model and year, and by VIN where the service supports it. Confirm the current web address and fields before building.
2. Check when a car is added, then about once a week in the background, and each time the app opens if the last check is older than a day.
3. A new recall sends a notification and appears as a red chip on the vehicle card.
4. The Vehicle detail screen has a Recalls row. It says "No recalls found, checked today" or "2 recalls", and opens a list. Each recall shows the problem, the risk, the fix, the recall number and the date.
5. Each recall can be marked as "Fixed" or "Dismissed".

Things to be honest about:
- A lookup by make, model and year lists recalls that exist for that kind of car. It cannot tell whether your car was already repaired. That is why marking a recall as fixed matters. Only a VIN based check can say whether your specific car is still open, so use it when a VIN is saved.
- It needs internet. When offline, show the last result with its date.

### 3. Where did I park

What it does: remembers where the car was last parked and shows it on a map.

How it should work:
1. When the phone disconnects from the car's Bluetooth, save the phone's GPS position as the parking spot. Use the best of the last few GPS readings before the disconnect, because the last one can be poor inside a garage.
2. The vehicle card shows a "Parked" button with how long ago. Tapping it opens a full screen map with a pin, the time parked, the distance from you, and a Directions button that opens the phone's maps app.
3. If the GPS reading was weak, draw a circle around the pin that shows how uncertain it is, and say so.
4. When the phone connects to the car again, the card shows "In use" instead.
5. Keep the last 10 spots per vehicle, so a wrong one can be corrected.

Notes:
- It needs the same location permission as trip tracking, including location all the time.
- Map options: the Google Maps package needs an API key set up in a Google Cloud project. A map based on OpenStreetMap needs no key but has usage rules for map tiles. Pick one before building.

### 4. Editable maintenance intervals

What it does: lets you change how often each service is due, per vehicle.

How it should work:
1. Each vehicle has a maintenance schedule: a list of service types, each with an interval in miles, in months, or both. Both is the default, and "whichever comes first" applies.
2. New vehicles start with generic starting values. These are not the manufacturer's numbers, so label them "Starting value, check your owner's manual".
3. In the Reminders tab, tapping a service opens an edit sheet with miles and months fields, a switch to turn the service off, a "Reset to default" button, and a field to add your own service types.
4. Changing an interval recalculates the next due point from the last time that service was done, not from today. Show a preview before saving, for example "Next oil change moves from 51,000 mi to 53,000 mi".
5. Saving reschedules the notifications.

### 5. Backup to Google Drive

What it does: protects the data (cars, service history, reminders, receipt photos) if the phone is lost or replaced.

What goes in a backup: one file that holds the database, the receipt photos folder and the settings.

Two ways to build it:
- **Simple (build first):** "Back up now" creates the file and the phone's file picker lets you save it to Google Drive. "Restore" lets you pick a backup file. No Google sign in setup is needed in the app.
- **Automatic (build later):** the app signs in to your Google account and saves backups to its own hidden folder in Drive every week, on Wi Fi, keeping the last 5. This needs a Google Cloud project with sign in set up for the app. For a personal app, you add your own Google account as a test user.

Both versions: show the time of the last backup in Settings, warn before a restore replaces the current data, and make the restore work on a brand new install.

### 6. Receipt photos

What it does: attach one or more photos to a service record.

How it should work:
1. On the Add service screen, an "Add receipt" button offers Camera or Gallery. Several photos are allowed.
2. The app copies each photo into its own storage, shrinks it so the longest side is about 1,600 pixels, and saves it as a JPEG. A receipt stays readable and does not take much space.
3. The service record shows thumbnails. Tapping one opens it full screen with pinch to zoom. Photos can be deleted.
4. Photos are part of the backup.
5. Later idea: read the total and date off the receipt with text recognition and offer to fill them in.

This replaces the single photo path on ServiceRecords with a table that allows many photos.

### 7. Car specs when you add a car

What it does: when you add a car such as a 2016 Nissan Rogue SV AWD, the app fills in as many specs as it can find, and leaves clearly marked blanks for the rest.

How it should work:
1. In Add vehicle, pick year, make, model, trim and drivetrain, or type the VIN. Drivetrain (front wheel, all wheel, rear wheel, four wheel) becomes its own choice, because it is not part of the trim.
2. After saving, a Specs review screen opens with groups: Engine, Transmission and drive, Fuel economy, Capacities, Tires and wheels, Lights and wipers, Filters, Battery, Dimensions and weight.
3. Every spec shows where it came from: "From VIN", "From EPA", "You added it", or "Suggested". There is a tick to mark a spec as checked by you.
4. The specs live on the Details tab of the Vehicle detail screen.

Where the data can come from:

| Data | Source | Notes |
| --- | --- | --- |
| Engine size, cylinders, fuel type, drive type, body, transmission, weight rating | NHTSA VIN decoder (free) | Needs a VIN |
| Fuel economy, engine, transmission, drive, fuel type | EPA fuel economy service at fueleconomy.gov (free, no key) | Looked up by year, make and model |
| Oil type and amount, tire size, wiper sizes, bulb types, battery size, filter part numbers, fluid capacities | No reliable free source found | See below |

The maintenance specs in the last row matter most and are the hardest to get. The choices:
- **You type them in from the owner's manual.** The fields are already there and grouped, so it is quick. This is the most reliable.
- **A photo of the tire sidewall or the door sticker** to read tire size and pressure, using text recognition (later idea).
- **A paid vehicle data service.** Check cost and terms first.
- **An AI generated suggestion.** It can be wrong, and a wrong oil type or capacity can damage an engine. If used, mark the values "Suggested, verify before use", never use them to drive a reminder, and keep the tick unset until you confirm.

Do not promise that every spec is filled in automatically. Say what is filled in, where it came from, and what is left for you.

The vehicle catalog needs one more change: add drivetrain as a field, so "Rogue SV" and "Rogue SV AWD" are different cars.

### Data model additions for these features

| Table | Purpose and main columns |
| --- | --- |
| Recalls | vehicleId, campaignNumber, component, summary, consequence, remedy, reportDate, status (new, seen, fixed, dismissed), lastCheckedAt |
| ParkedLocations | vehicleId, latitude, longitude, accuracyMeters, parkedAt, note |
| MaintenanceIntervals | vehicleId, serviceType, intervalMiles, intervalMonths, enabled, isCustom, defaultMiles, defaultMonths |
| ReceiptPhotos | serviceRecordId, filePath, addedAt (replaces the photoPath column on ServiceRecords) |
| VehicleSpecs | vehicleId, group, name, value, source (vin, epa, manual, suggested), checked, updatedAt |
| Vehicles | add drivetrain, lastRecallCheckAt |
| BackupLog | createdAt, destination, sizeBytes, success |

### Open questions for these features

- Which map should the parking screen use, Google Maps (needs a key) or OpenStreetMap (no key)?
- For specs, is typing in the manual specs once per car acceptable, or is a paid data source worth looking at?
- Should backups stay manual for the first version?

## Mockup reference

The mockup boards are named "A Home" and "A Vehicle detail" in the shared mockup canvas. The widget boards are named "Widgets on the home screen" and "All widgets, dark and light". The other options on that canvas (A2, A3, A4, B to I) are alternatives and are not part of this guide. A2 is the dark version of this design and A4 shows a tile grid layout, so they are good sources if you want a dark theme or a more compact home screen later.
