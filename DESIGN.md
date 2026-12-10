# CarVitals design: Option A, Dashboard cards

This is the visual and layout guide for the app, based on mockup A. The Home screen, the Vehicle detail screen and the widgets must look exactly like the mockups saved in this repo. Everything else follows the same colors, type and patterns.

## Match the mockups exactly

### Source of truth

The mockups are saved in this repo in `docs/mockups/`. Each one is a plain HTML file with every size, color and space written inline, plus a 2x picture of how it looks. Open the HTML in a browser, or read it, to get any measurement.

| Screen or widget | HTML file | Picture |
| --- | --- | --- |
| Home (Garage) | docs/mockups/a_home.html | docs/mockups/a_home.png |
| Vehicle detail, History tab | docs/mockups/a_vehicle_detail.html | docs/mockups/a_vehicle_detail.png |
| Widgets on a home screen | docs/mockups/widgets_on_home_screen.html | docs/mockups/widgets_on_home_screen.png |
| All widgets, dark and light | docs/mockups/widgets_all_dark_and_light.html | docs/mockups/widgets_all_dark_and_light.png |
| Photo widgets | docs/mockups/widgets_photo.html | docs/mockups/widgets_photo.png |

The drawn car used in the widgets is saved as `assets/images/car_top_view_grey.svg` and `assets/images/car_top_view_blue.svg`. Use these files, do not redraw the car.

### Rules

1. **One mockup pixel is one Flutter logical pixel** (the same as one dp on Android). A 20 pixel margin in the mockup is 20 in Flutter.
2. **The mockup wins.** If this guide's text and a mockup ever disagree, build what the mockup shows, then fix the text here.
3. **Use the exact hex values** from the Color table and the mockup files. Do not swap in Material theme colors or nearby shades.
4. **Use the Inter font** at the exact sizes and weights listed. Bundle it in the app so it works offline. The photo widget headline uses weight 800.
5. **Add nothing the mockup does not show:** no shadows, no gradients, no extra borders, no ripple colors that change the look of a card.
6. **The words in the mockups are sample data.** Layout, sizes and colors must match. The text itself comes from the database.

### What counts as covered

- **Exact match required:** Home, Vehicle detail (History tab), and all eight widgets, in the sizes and states shown.
- **Not in the mockups yet:** Add vehicle, Add service, Reminders, History, Settings and the other screens in "Screens still to design". Build them with the same colors, type, spacing, cards and buttons. They cannot be checked against a mockup until one exists.

### Allowed differences

- **Real content:** lists scroll, and names can wrap to two lines. The mockups show everything fitting on one screen.
- **Phone width:** the mockups are 390 wide. Real phones vary, so cards stretch to fit while the 20 pixel side margins stay.
- **Phone parts:** the status bar, the navigation bar and the dock in the widget pictures belong to the phone, not the app.
- **Blur:** Android widgets cannot blur what is behind them, so the photo widgets use the see through fill described below. The Frosted and Liquid glass styles under "Widget appearance styles" are drawn imitations, not real blur.
- **Text height:** the same font can sit 1 or 2 pixels differently between a browser and Flutter. That is fine. Anything bigger is a bug.

### How to check a screen

1. Run the app on a 390 by 844 device or emulator, so the width matches.
2. Take a screenshot.
3. Put it over the matching picture in `docs/mockups/` at 50 percent opacity in any image editor. Edges of cards, text lines, buttons and bars should land on top of each other.
4. Go down the exact measurement tables below for any place that looks off.
5. For widgets, add each widget to the home screen and compare it with `widgets_all_dark_and_light.png` and `widgets_photo.png`.

## Principles

1. **Cards on a quiet background.** Every group of information sits in a white card on a pale grey page.
2. **Status at a glance.** Colored chips and progress bars tell you what needs attention without reading.
3. **One main action per screen.** A blue filled button is the main action. Everything else is quieter.
4. **No shadows, thin borders.** Cards are separated by a 1px border, not by depth.
5. **Big tap targets.** Anything tappable is at least 44 by 44.

## Color

| Token | Hex (light) | Hex (dark) | Used for |
| --- | --- | --- | --- |
| background | #FFFBF4 | #11120D | Screen background |
| surface | #D8CFBC | #1C1D16 | Cards, tab bar, list containers |
| border | #C2B8A3 | #2E2F25 | Card borders, dividers, empty progress track |
| text | #11120D | #FFFBF4 | Main text |
| textMuted | #4D4B41 | #A8A08F | Secondary text, labels, captions |
| primary | #565449 | #D8CFBC | Main buttons, info dots, normal progress fill |
| primaryText | #565449 | #D8CFBC | Active tab label, text links |
| primarySoft | #C8BEA8 | #565449 | Secondary tiles, chips and soft buttons (for example Add car) |
| primarySoftText | #11120D | #FFFBF4 | Text on primarySoft |
| outline | #8F8877 | #4A4A3E | Border of secondary buttons and tab underline |
| warningFill | #AC5A24 | #D9894B | Progress bar and dot for something due soon |
| warningBg | #F2DCC6 | #3B2A1B | Due soon chip background |
| warningText | #7E3F15 | #E6A06A | Due soon chip text |
| successBg | #E0E2CC | #272B1D | All caught up chip background |
| successText | #46502C | #B4BA8E | All caught up chip text |
| dangerBg | #F0D5CB | #3A201A | Overdue chip background |
| dangerText | #80331F | #E0998A | Overdue chip text, overdue bar |
| onPrimary | #FFFBF4 | #11120D | Text and icons on primary buttons |

**Stone palette (2026-12-10):** smoky black #11120D, olive drab #565449, bone #D8CFBC and floral white #FFFBF4. Dark: smoky black background, a lighter shade of it (#1C1D16) for cards, bone for buttons, the active tab and progress bars, floral white text, olive drab for secondary tiles and chips. Light: floral white background, bone cards and tiles, smoky black text, olive drab buttons and active tab. The four colors have no warning, success or danger color, so these are added as muted earth tones: orange for due soon (#D9894B dark, #AC5A24 light), sage for all caught up and terracotta for overdue. The light due soon bar is #AC5A24 rather than #B4622B because #B4622B is only 2.87 to 1 on the bone cards, and a bar needs 3 to 1. No blue is left anywhere in the app. Mockups: `docs/mockups/a_home_stone_dark`, `a_home_stone_light`, `a_vehicle_detail_stone_dark` and `a_vehicle_detail_stone_light` (.html and .png). The older mockups were drawn in earlier palettes, so for colors this table wins.

Contrast, text on its background (target 4.5 to 1):

| Pair | Light | Dark |
| --- | --- | --- |
| text on background | 18.24 | 18.24 |
| text on surface | 12.16 | 16.46 |
| textMuted on background | 8.49 | 7.25 |
| textMuted on surface | 5.66 | 6.54 |
| primaryText on surface | 4.92 | 10.97 |
| onPrimary on primary | 7.38 | 12.16 |
| primarySoftText on primarySoft | 10.20 | 7.38 |
| warningText on warningBg | 6.07 | 6.26 |
| successText on successBg | 6.51 | 7.14 |
| dangerText on dangerBg | 6.26 | 6.49 |

Bars and dots (target 3 to 1): warningFill on surface 3.16 light, 6.17 dark; primary on surface 4.92 light, 10.97 dark. test/palette_test.dart checks the text pairs, and test/widget_look_test.dart checks the widget colors.

The colors live in `AppPalette.light` and `AppPalette.dark` in `lib/ui/theme/app_theme.dart`, the four Stone colors in `StoneColors`, and the widget colors in `WidgetColors` in the same file. No widget file holds a hex value. `AppColors` reads whichever palette is active, so never put one in a `const` expression. Settings has Light, Dark or Follow phone (the default), saved as `theme_mode`, and the open screens switch at once without a restart. The status bar and navigation bar icons follow the theme. The receipt viewer stays black in both. The Android startup screen is floral white or smoky black to match, and the app icon background is smoky black.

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
| Bottom tab bar | Height 72 plus a 1px top border, 73 in total (measured from a_home.png, where the border starts at y 771 on an 844 tall screen) |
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
- **AppBottomBar.** Four tabs: Garage, Reminders, Glovebox, Settings.

## Screens

### 1. Home (Garage)

Top to bottom:
1. Title "Garage" with a soft "Add car" button on the right. A line underneath says how many vehicles and reminders there are.
2. VehicleCompactCard for every vehicle, most urgent first.
3. (Removed: the VehicleHeroCard. The user chose compact cards for every car, Dec 2026. This overrides the a_home mockup. The widget is kept in the code, unused. Update mileage and Log service are on the Vehicle detail screen: the Miles tile and Add service.)
4. Section "Coming up" with a ReminderRow list across all vehicles, sorted by urgency.
5. Bottom bar with Garage active.

Data: Vehicles (nickname, year, make, model, trim, current mileage), Reminders (service type, due date, due mileage, completed), ServiceRecords (last service mileage for the progress bar).

The compact card's chip shows a short status (Due soon, Overdue, All caught up). When something is due, a third line in the status color says what, for example "Oil change due in 350 mi".

### Reminders tab

Same layout as Home: title, a line of help, then one VehicleCompactCard per car whose second line counts reminders ("2 reminders, 7 not logged yet"). Tapping a card opens that car's reminders: "Back to reminders", the car name and mileage, Add reminder, every schedule item and one time reminder as a ReminderRow, and "Add a service to the schedule". The tab has its own Navigator like Garage, so the bottom bar stays.

### 2. Vehicle detail

Top to bottom:
1. A "Back to garage" link and the full vehicle name.
2. Three StatTiles: Miles, Spent this year, Services.
3. SegmentedTabs: History, Reminders, Details.
4. History tab: a ServiceRecordCard list, newest first.
5. A full width "Add service" button above the bottom bar.

Data: Vehicles, ServiceRecords (sum of costs for the current year, count), Reminders for the Reminders tab.

## Exact specs for the mockup screens

All sizes are logical pixels. "Font" is size, then weight. Screen size in the mockup is 390 by 844. Colors are the tokens from the Color table.

### Home screen (a_home)

Screen background #F4F6FA. Content padding: 28 top, 20 left and right. The bottom bar sits on top of the content, so the scrolling area needs 72 pixels of bottom room.

| Element | Measurements |
| --- | --- |
| Header row | Title on the left, button on the right, centered vertically |
| Title "Garage" | Font 30, 700, text, no margin |
| "Add car" button | Height 44, padding 0 16, radius 22, background primarySoft, text primarySoftText, font 14, 600 |
| Subtitle | Margin top 2, font 14, 400, textMuted, "2 vehicles, 3 reminders" |
| Hero card | Margin top 18, background surface, 1px border, radius 20, padding 20 |
| Vehicle name | Font 20, 700, text |
| Mileage | Margin top 2, font 15, 400, textMuted |
| Status chip | Margin top 12, padding 5 vertical and 10 horizontal, radius 12, background warningBg, text warningText, font 13, 600, hugs its text |
| Progress bar | Margin top 14, height 10, radius 5, track color border, fill warningFill at 85 percent of the width, same height and radius |
| Bar caption | Margin top 8, font 13, 400, textMuted |
| Hero buttons row | Margin top 16, two buttons of equal width, gap 10, height 44, radius 12 |
| Update mileage button | Background primary, text white, font 15, 600 |
| Log service button | Background surface, 1px border outline, text text, font 15, 600 |
| Second vehicle card | Margin top 12, surface, 1px border, radius 20, padding 16 vertical and 20 horizontal, name and mileage on the left, chip on the right, centered vertically |
| Second card name | Font 17, 700, text |
| Second card mileage | Margin top 2, font 14, 400, textMuted |
| All caught up chip | Padding 5 and 10, radius 12, background successBg, text successText, font 13, 600 |
| "Coming up" heading | Margin 24 top and 10 bottom, font 18, 700, text |
| Reminder list card | Surface, 1px border, radius 20, rows divided by 1px border lines (none under the last row) |
| Reminder row | Padding 14 vertical and 16 horizontal, gap 12 between dot, text and value, centered vertically |
| Row dot | 10 by 10, radius 5. Warning rows use warningFill, normal rows use primary |
| Row title | Font 15, 600, text |
| Row subtitle (vehicle) | Font 13, 400, textMuted |
| Row value (miles or date) | Font 14, 600, text, right aligned |
| Bottom bar | Height 72 plus the 1px top border (73 in total), background surface, four equal text buttons |
| Tab labels | Font 13. Active: 700, primaryText. Inactive: 500, textMuted |

Row contents in the mockup: Oil change, Civic, 750 mi (warning dot). Tire rotation, Civic, Jun 1. Cabin air filter, F-150, Jul 15.

### Vehicle detail screen, History tab (a_vehicle_detail)

Screen background #F4F6FA. Content padding: 20 top, 20 left and right.

| Element | Measurements |
| --- | --- |
| Back link "Back to garage" | Height 44, no padding, no background, font 15, 600, primaryText |
| Title | No margin, font 24, 700, text, the full vehicle name |
| Stat tile grid | Margin top 14, three equal columns, gap 10 |
| Stat tile | Surface, 1px border, radius 14, padding 12 |
| Stat value | Font 18, 700, text |
| Stat label | Margin top 2, font 12, 400, textMuted. Can wrap to two lines ("Spent this year") |
| Tabs row | Margin top 16, 1px bottom line in outline, three equal tabs |
| Tab | Height 44, no background. Active: 3px bottom line in primary, font 14, 700, primaryText. Inactive: font 14, 500, textMuted |
| Record list | Margin top 12, cards stacked with gap 10 |
| Service record card | Surface, 1px border, radius 16, padding 14 vertical and 16 horizontal, text on the left, cost on the right, centered vertically |
| Record title | Font 16, 600, text |
| Record subtitle | Margin top 2, font 13, 400, textMuted, date then mileage, for example "Mar 12, 45,800 mi" |
| Record cost | Font 15, 600, text |
| "Add service" button | Fixed 20 from each side and 88 from the bottom, height 52, radius 26, background primary, text white, font 16, 700 |
| Bottom bar | Same as the Home screen, Garage tab active |

Record contents in the mockup: Oil change, Mar 12, 45,800 mi, $74. Tire rotation, Jan 28, 43,900 mi, $35. Front brake pads, Nov 3, 41,200 mi, $289. Engine air filter, Sep 15, 39,600 mi, $28. Stat tiles: 48,250 Miles, $612 Spent this year, 14 Services.

### Widgets

#### Theme values

| Value | Dark | Light | Photo |
| --- | --- | --- | --- |
| Background | #2B2118 | #FFFDF7 | rgba(34,29,26,0.78) |
| Border (1px) | #4D3F30 | #E3DAC3 | rgba(255,255,255,0.20) |
| Text | #F7F3E3 | #2B2118 | #FFFFFF |
| Muted text | #B3B6B7 | #65563F | #D6CFC8 |
| Empty track | #4D3F30 | #E3DAC3 | rgba(255,255,255,0.20) |
| Accent (due soon) | #E0A93B | #9A7236 | #E0A93B |
| Grey dot | #7A6E60 | #B3B6B7 | not used |
| Map pin | #AF9164 | #6F1A07 | not used |
| Map ground | #1F1812 | #E8E0CB | not used |
| Map roads | #3A2E22 | #FFFDF7 | not used |

Every widget: corner radius 28, 1px border, content clipped to the rounded shape, font Inter. Widths below are for a 4 column widget (350) and a 2 column widget (170). Offsets are measured inside the border from the top left corner of the widget.

The drawn car is the SVG from `assets/images/`, 160 by 300, turned 90 degrees clockwise so the nose points right. The grey car is used on the dark and light widgets, the blue one on the photo widgets. A box size below means the size of the SVG before it is turned. The turned car is that box with width and height swapped, centered on the same point.

#### Hero, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Vehicle name | Left 18, top 16, font 15, 600, muted |
| Miles number "750" | Margin top 4, font 46, 700, line height 1.05, text. Followed by " mi" in font 18, 600, muted |
| Caption "to oil change" | Font 13, 400, muted |
| Next line | Left 18, bottom 14, font 13, muted for "Next: " and text, 600 for the service and date |
| Car | Box 96 by 180, left 200, top minus 5, turned 90 degrees |

#### Coming up, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Content padding | 14 top, 18 left and right |
| Heading "Civic, coming up" | Font 13, muted, margin bottom 6 |
| Row | Height 36, gap 10, 1px bottom line in the border color except on the last row |
| Dot | 9 by 9, radius 5. First row accent, others grey dot |
| Service name | Font 14, 600, text, fills the row |
| Value | Font 13, 400, muted |

#### Driven this week, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Label "Driven this week" | Left 18, top 16, font 13, muted |
| Number "142" | Margin top 4, font 34, 700, text. Followed by " mi" in font 15, 600, muted |
| Caption "Tracked by Bluetooth" | Margin top 4, font 12, muted |
| Bars | Right 16, bottom 14, seven columns each 22 wide with gap 6, bottoms aligned |
| Bar | Width 14, radius 5. Heights Monday to Sunday: 40, 22, 58, 10, 48, 70, 16. Today (Saturday in the mockup) uses accent, the rest use the empty track color |
| Day letter | Font 11, muted, margin top 5 under its bar |

#### Oil ring, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Ring | 96 by 96 at left 37, top 14. Radius 40, stroke 8, rounded ends, starts at the top and runs clockwise. Track uses the empty track color, progress uses accent (85 percent in the mockup) |
| Number in the ring | Centered, font 24, 700, text |
| Title "Oil change" | Top 118, centered, font 15, 600 |
| Subtitle "Civic, miles left" | Centered, margin top 2, font 12, muted |

#### Parked car, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Map | Full width, 92 tall, at the top, ground color from the theme |
| Roads | Three straight roads in the road color: one from the left edge at height 62 to the right edge at height 40, 8 thick. One from the top at x 60 to the bottom at x 84, 6 thick. One from the top at x 118 to the bottom at x 130, 5 thick |
| Pin | Circle at x 92, y 50, radius 9, pin color, with a white dot of radius 3.5 in the middle |
| Text block | Padding 8 vertical and 14 horizontal |
| "Parked 2:09 PM" | Font 12, muted |
| "0.4 mi away" | Margin top 1, font 15, 600, text |

Map positions above are for the drawn placeholder map. With a Maps key the widget shows a picture of the real Google map, centred on the spot (MapSnapshot.kt: the Maps SDK in lite mode, laid out off screen and photographed, one PNG per spot, size and theme). The pin is drawn by Flutter at the centre, the same size. Points of interest are hidden; dark uses the widget map colors. The Google logo must stay visible, so the map is padded to put it in the top left, clear of the text and the Walk back chip. If the map cannot be made, the placeholder is drawn.

#### Strip, 4 by 1 (350 by 80)

| Element | Measurements |
| --- | --- |
| Layout | One row, padding 0 18, gap 12, centered vertically |
| Ring | 48 by 48, radius 19, stroke 5, no number inside |
| Title "Oil in 750 mi" | Font 16, 700, text |
| Subtitle "Civic, 48,250 mi est." | Font 12, muted |
| Right block | Right aligned. "Tires" font 12, muted. "Jun 1" font 15, 600, text |

#### Photo hero, 4 by 3 (350 by 284), photo theme

| Element | Measurements |
| --- | --- |
| Vehicle name | Left 18, top 14, capitals, font 13, 700, letter spacing 1 |
| "Updated 9:41 AM" | Right 18, top 15, font 12, muted |
| Headline "ALL" over "GOOD" | Left 18, top 38, font 54, weight 800, line height 0.92, letter spacing minus 1.5 |
| Car | Blue car, box 96 by 180, left 187, top 25, turned 90 degrees. It sits in front of the headline and covers the end of the last word, and must not touch the progress row |
| Progress row | Left and right 18, top 170 |
| "Oil life" | Font 13, muted |
| Miles left | Right aligned, number font 20, 700, then " mi left" in font 13, 600, muted. Baseline aligned with the label |
| Progress bar | Margin top 6, height 7, radius 4, track rgba(255,255,255,0.20), fill accent at 85 percent |
| Quick buttons | Left and right 18, bottom 14, four equal buttons, gap 8 |
| Quick button | Height 50, radius 14, background rgba(255,255,255,0.10), 1px border rgba(255,255,255,0.18), icon 18 by 18 with a 2px white stroke and round ends, label under it in font 11, 500, gap 3, everything centered |
| Button labels and icons | Log (plus), Miles (gauge arc with a needle), Parked (map pin), Recalls (shield). The icon paths are in widgets_photo.html |

#### Garage stack, 4 by 3 (350 by 240), photo theme

| Element | Measurements |
| --- | --- |
| Outer widget | Padding 12, two cards stacked with gap 8 |
| Vehicle card | Height 104, radius 20, background rgba(255,255,255,0.08), 1px border rgba(255,255,255,0.14) |
| Name | Left 16, top 14, font 16, 700 |
| Mileage | Margin top 2, font 13, muted, for example "48,250 mi est." |
| Status row | Margin top 8, font 13, dot 8 by 8 with radius 4, gap 6. Dot is accent for due soon and #86EFAC for all good |
| Car | Blue car, box 56 by 106, left 204, top minus 4, turned 90 degrees |

#### How the widgets sit in the widget pictures

In `widgets_on_home_screen`, the widgets are 20 from each side and start 56 from the top, with a gap of 12 between rows. The two 2 by 2 widgets sit side by side with a gap of 10. In `widgets_photo` the gap between the two widgets is 14. The rounded dock at the bottom of those pictures is the phone's own dock, not part of the app.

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

1. **Add vehicle (built in Phase 2, also used for Edit car).** Pick make, then model, then trim from the catalog, with a "My car is not listed" option that shows typed fields. Then year, nickname, mileage and an optional VIN.
2. **Update mileage (built in Phase 3).** A small bottom sheet with one number field.
3. **Add service (built in Phase 3, with one tap Quick log buttons).** Type, date, mileage, cost, notes, photo.
4. **Add reminder.** Service type, due by date, miles, or both, plus an optional repeat.
5. **Reminders tab.** All reminders grouped by vehicle or by urgency.
6. **Glovebox tab** (replaces the History tab, 2026-12-10). Photos of the registration, insurance card, title and other car papers, taken with the camera or picked from the gallery, grouped by car, each with an optional expiry date (notifications 30 days before and on the day, at 9:00). Locked behind the phone's own screen lock (fingerprint, face, PIN, pattern or password), locked again on leaving the tab or the app, and kept out of screenshots while open. The photos are in the app's private folder and are not separately encrypted, and they are included, unencrypted, in backup files.
7. **Settings.** Units (miles or kilometers), Appearance (Light, Dark or Follow phone, built in Phase 5b), notification preferences, export, and the Mileage tracking section described below.
8. **Trips list.** Recent trips with distance and date (Bluetooth tracking).
9. **Parking map.** Full screen map with the pin, time parked and a Directions button.
10. **Recalls.** List and detail for each recall.
11. **Maintenance schedule.** The editable list of intervals and its edit sheet.
12. **Backup and restore.** In Settings, with the last backup time.
13. **Specs review.** The grouped specs screen shown after adding a car.
14. **Receipt viewer (built in Phase 3).** Full screen photo with pinch to zoom.
15. **Car photo.** Source picker, crop, cutout preview and paint color.
16. **Widget setup.** Pick the vehicle, the theme and which service the ring shows.

## Flutter notes

- Build a single AppTheme class that holds the color and text style tokens above, and use it through ThemeData instead of hardcoding hex values in widgets.
- Inter can come from the google_fonts package or be bundled as a font asset. Bundling works offline from the first launch, so it is the safer choice for this app.
- The bottom bar, cards and buttons are small custom widgets in `lib/ui/widgets/`, not NavigationBar, Card or the Material buttons. The mockup bar is text only with no icons or selection pill, and the cards have no elevation and no ripple, so the stock widgets would add things the mockup does not show.
- **Borders:** use `Container` (not `DecoratedBox`) for anything with a 1px border. `Container` adds the border width to the padding, like CSS does. `DecoratedBox` only paints it, which puts content 1px off.
- **Line height:** the mockups were drawn in a browser, which rounds Inter's ascent (0.96875 em) and descent (0.2412 em) to whole pixels, so a 15px line is 19px tall and a 13px line is 16px. `AppText.lineHeightFor` copies that. Without an explicit height Flutter adds the font's line gap, and every text block is about 15 percent too tall.
- **Inter** is one variable font (`assets/fonts/Inter.ttf`, with its license beside it). Weight is set on the wght axis in `AppText`. Text in the mockup PNGs is set about a quarter pixel per character tighter than Flutter sets it, so long lines are 2 to 3 percent narrower there. That comes from the browser's rendering, so it is left alone.
- **Checking a screen without a phone:** a widget test can render the app at 390 by 844 with Inter loaded and write a 2x PNG, which diffs cleanly against the mockup PNG. In Phase 1 every card edge, divider and the bottom bar landed on the same pixel as the mockup, and text rows were within 1 pixel.
- Keep the home screen scrollable with the bottom bar fixed. The mockups showed it all fitting on one screen, but real data will not.
- Register the two car drawings in `pubspec.yaml` under assets (`assets/images/`) and draw them with the flutter_svg package. Widgets on the Android home screen are drawn natively, so the car also has to be handed to the widget as an image (see the widget notes).
- Add semantic labels on every icon only button, and do not rely on color alone for status. The chip text says the status in words.

## Mileage tracking and reminders

Status: the fail safe (manual mileage and date estimates) is built in Phase 4. Bluetooth trip tracking is Phase 7, designed in "Phase 7 build design" below.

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

As built in Phase 4 (`lib/logic/reminder_engine.dart`, pure Dart with unit tests):
- The average uses the oldest reading within 90 days. If that is too few, it falls back to readings within 365 days. A negative rate or more than 1,000 mi a day shows no estimate. An average more than 60 days old is marked "may be out of date".
- The estimated date is worked out on every load, not stored, so there is no estimatedDueDate column.
- Due soon is within 500 mi, 30 days, or an estimated date within 30 days. Overdue comes only from firm facts (the typed mileage or a set date), never from an estimate.
- Notifications: a firm date gets one 7 days before and one on the day, at 9:00. An estimate gets one 10 days before the estimated date (or on the day if that has passed), at 9:00. Overdue and never logged services get none. The mileage nudge comes 30 and 60 days after the latest reading, at 10:00.
- Oil change countdown (added 2026-12-09): a notification right away when the miles left fall to 250, then 100, then 25 ("Last reminder"). Miles left use the trip estimate when it is lower, marked with "~". Each step is sent once per oil change (remembered as `milestone.*` settings); passing several at once sends only the lowest; at or past due the due notices take over. It runs when a reading is typed and after every drive, including the background refresh. Oil change only.
- The plan is rebuilt after every change and replaces all pending notifications. Alarms are inexact, so Android may deliver a few minutes late, but they survive a reboot.
- Services never logged show "Not logged" and get no due point until the first record. One time reminders (Add reminder) have no repeat.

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
| MileageReadings (built in Phase 3) | vehicleId, mileage, readAt, source (manual, service, trip estimate), serviceRecordId (set for service readings, so deleting a record removes its reading) |
| Trips (new) | vehicleId, startedAt, endedAt, distanceMiles |
| Vehicles | trackingMode (written: bluetooth or manual, default manual), soldDate, soldMileage, soldPrice (written); bluetoothName, bluetoothAddress, gpsCalibration (starts at 1.0) still to add |
| Reminders | estimatedDueDate: not stored, worked out on every load (Phase 4) |
| MaintenanceIntervals (built in Phase 4) | vehicleId, serviceType, intervalMiles, intervalMonths, enabled, isCustom, defaultMiles, defaultMonths; one row per car and service |
| AppSettings (built in Phase 4) | key, value (for example the mileage nudge switch) |

### Interface changes

- **Update mileage sheet:** one number field. Saving it adds a MileageReadings row and recalculates reminders.
- **Reminder rows and chips:** a mileage reminder also shows its estimated date, for example "750 mi, about Aug 19". Use the same Due soon rules as before, applied to the estimate.
- **Vehicle detail, Details tab:** shows the tracking mode (Bluetooth or Manual), the linked Bluetooth device if any, and the current correction factor in plain words.
- **Settings:** a "Mileage tracking" section with the monthly nudge switch, the Bluetooth device picker, the tracking switch and the battery tip.
- **Trips list:** a simple list of recent trips with distance and date, each swipeable to delete.

### Open questions

- Is a monthly mileage nudge acceptable, or would it get ignored? If it would be ignored, photo of the odometer is the next idea to try.
- Should the app ask to confirm the estimated mileage after a few weeks of trips, for example "Is your odometer around 48,900?"

### Phase 7 build design

Written before building, as PLAN.md asks. Choices made on 2026-12-09.

**Who does what.** The Kotlin side tracks drives, because Flutter is not running when the phone connects in your pocket. The Drift database stays owned by Dart. Kotlin never writes to it.

1. **Link (Dart to Kotlin).** Settings saves the car's Bluetooth name and address on the vehicle. After every garage change, Dart sends the list of owned cars in Bluetooth mode (address, vehicle id, short name) to Kotlin, which keeps it in SharedPreferences. A sold car or a car in manual mode is not on the list, so its device is ignored.
2. **Connect.** A manifest receiver for `BluetoothDevice.ACTION_ACL_CONNECTED` and `ACTION_ACL_DISCONNECTED` (both are exempt from Android's implicit broadcast limits) checks the address against the list. On connect it starts `TripService`, a foreground service of type `location`, with a quiet ongoing notification ("Tracking a drive in your Rogue, 3.2 mi").
3. **Measure.** `TripService` asks the platform `LocationManager` for GPS fixes every second (no Google Play services dependency). `DistanceMeter` (plain Kotlin, unit tested) adds up the distance:
   - Fixes worse than 30 m accuracy are skipped.
   - Distance is measured from an anchor point. The anchor only moves once the phone is clearly away from it (more than the larger of 8 m and the two fixes' average accuracy), so GPS jitter while stopped at a light adds nothing and no distance is lost on slow streets.
   - A jump faster than 70 m/s (157 mph) is a bad fix and is dropped.
   - The trip's progress is saved every 15 seconds, so a killed service loses at most 15 seconds of driving.
4. **Disconnect.** The trip ends. Trips under 0.1 mile (sitting in the car) are dropped. The parking spot is the best accuracy fix from the last 2 minutes, because the last fix in a garage is often poor. If the service was killed, the receiver ends the saved trip itself and uses the phone's last known location for parking.
5. **Hand over (Kotlin to Dart).** Finished trips and parking spots go into a small queue file. Each event has a random id. When the app opens, comes to the front, or is told a trip just ended, Dart reads the queue, inserts the events into Drift (the id is unique, so an event can never be counted twice), then tells Kotlin to delete them.
6. **A safety stop.** A trip that runs over 8 hours ends on its own.

**When Android blocks the start.** Android 12 and newer only let a background app start a location service in some cases. One of them is when battery optimization is off for the app, which is Samsung's "Unrestricted" setting. The setup screen checks it and asks for it. If the start is still refused, the app posts a notification, "Tap to track this drive", and tapping it starts tracking. Location must be "Allow all the time", and Bluetooth needs the Nearby devices permission (Android 12 and newer).

**Database (schema 6).**
- Vehicles: `bluetoothName`, `bluetoothAddress`, `gpsCalibration` (starts at 1.0).
- Trips: vehicleId, eventId (unique), startedAt, endedAt, rawMiles (what GPS measured), isTest.
- ParkedLocations: vehicleId, eventId (unique), latitude, longitude, accuracyMeters, parkedAt. Only the newest 10 per car are kept.

**Estimated mileage.** The typed mileage stays the firm number. Overdue still comes only from firm facts.
- Estimated mileage = the newest typed reading (manual or service) + each later trip's rawMiles × the car's calibration. Test trips never count. A trip that was already going when the reading was typed (the odometer typed in the car after the phone connected) counts the share of its time after the reading.
- After a drive ends with the app closed, the trip is saved, the widgets redrawn and reminders rescheduled in the background (`BackgroundRefresh.kt`, `lib/background.dart`). Widgets show trip based miles left with "~".
- When the estimate is above the typed number, Home and Vehicle detail show it with "est." ("48,612 mi est."). The Update mileage sheet still asks for the real odometer.
- Reminders use the estimate for Due soon and for the estimated due date ("probably due now" when the estimate has passed the due mileage). The daily average gets the estimate as an extra, newest point, so trips keep the date estimates current without typing.

**Calibration.** When you type an odometer reading for a car in Bluetooth mode, the app compares the miles since the previous typed reading with the raw GPS miles of the trips between them (pure Dart, unit tested):
- It only learns from at least 25 GPS miles.
- It only learns when the two agree within 10 percent. A bigger gap means a missed trip (phone at home) or a passenger's phone, not GPS error.
- It blends the new ratio in by weight (more miles, more weight, at most half), and the factor stays between 0.95 and 1.05, so one bad entry cannot wreck it.
- The Details tab says it in words, for example "GPS reads about 0.4% low, corrected", or "Not calibrated yet".

**Screens.**
- Settings, Mileage tracking: one row per car, opening a setup screen. It shows four checks with a button each: Nearby devices, Location all the time, Battery unrestricted, Notifications. Below them are the paired device list to pick the car's Bluetooth, the "Track mileage with Bluetooth" switch, and a "Test tracking" start and stop for a walk or drive without the car's Bluetooth. Test trips are marked Test and never count.
- Vehicle detail, Details tab: Parked and Trips rows. Trips is a list of recent trips with distance and time, each swipeable to delete.
- Home card: "Parked 2 h ago" or "Driving now" as a line under the mileage.
- Parking screen: a Google map with a pin and an accuracy circle, the time parked, distance from you and a Directions button that opens Google Maps. The API key is read from `android/local.properties` (`MAPS_API_KEY=...`), which git ignores. Without a key the screen shows the same facts and an "Open in Maps" button instead of the map.

**Drive started alert (added 2026-12-09).** When tracking starts, a pop up alert "Tracking your drive" appears on the "Drive alerts" channel (high importance) and clears itself after two minutes. The quiet ongoing "Tracking a drive" notice stays on the low importance channel for the whole drive. "Tap to track this drive" and tracking problems also use the alerts channel so they are not missed. Either channel can be silenced in Android's notification settings.

### Owner's manual link

The Details tab has an "Owner's manual" row. For makers whose US owner page was checked to load (2026-12-09: Acura, Chevrolet, Genesis, Honda, Hyundai, Infiniti, Kia, Mazda, Mercedes-Benz, Nissan, Subaru, Toyota, Volkswagen) it opens that page. For any other make it opens a web search for "year make model owner's manual". The list is in `lib/logic/manual_links.dart`. Manuals are not downloaded or stored by the app.

## Cars you no longer own

Status: built in Phase 2 (database, Sold sheet, Delete dialog, Sold cars list, Restore). The delete step is a confirm dialog for now. Slide to confirm comes in Phase 5, and Export history first in Phase 9.

Two different actions, kept apart so nobody loses history by accident:

| Action | What it does | Undo |
|---|---|---|
| **Sold or no longer own it** (the normal choice) | Hides the car from Home. Keeps every service record, receipt photo and trip. Ends its reminders and cancels their notifications. Saves the sold date, the mileage at sale and the sale price (all optional). | Yes: "Restore" on the sold car |
| **Delete permanently** | Removes the car, its records, reminders and trips for good | No |

- **Where:** Vehicle detail, the three dot menu, "Sold or no longer own". "Delete permanently" is a second, red item in the same menu, below it.
- **Sold sheet:** date (defaults to today), mileage (defaults to the current mileage), price (optional), and a "Mark as sold" button. A short line says history is kept.
- **Delete confirm:** a dialog that names the car and says how many service records will go, with the red button labeled "Delete car and records". Offer "Export history first" (CSV or PDF) in the same dialog. Use slide to confirm for the final step.
- **Where sold cars live:** a "Sold cars" row at the bottom of Home, or in Settings, opening a simple list with sold date and a Restore action. Hidden when there are none.
- **After marking sold:** the car's widgets show "Sold" with the sold date, and stop updating. The Bluetooth link is turned off for that car, and the Bluetooth device can be linked to a new car. The service history PDF is still available, which is handy for the buyer.
- **Database:** Vehicles has soldDate, soldMileage and soldPrice (null soldDate means still owned). `markSold`, `restoreVehicle`, `deleteVehicle` and `watchSoldVehicles` are in `lib/data/database.dart`. Notifications cannot be cancelled from the database layer, so the screen code that calls `markSold` or `deleteVehicle` must cancel that car's scheduled notifications first.
- **Edge case:** if the user deletes their only car, Home shows the "Add your first car" empty state.

## Manual mileage mode (cars without Bluetooth)

Status: planned. This is the same fail safe described above, now a proper per car setting, so a car with no Bluetooth (or a user who does not want location tracking) works fully.

- **A per car setting:** Vehicles has `trackingMode`, either `bluetooth` or `manual`. New cars start as `manual`, so nothing is needed to get going. The user can switch to Bluetooth later from the Details tab or Settings, after picking a Bluetooth device.
- **What manual mode does:**
  - The Update mileage sheet (one number) is the main way to keep mileage current. It is one tap from Home and from the car's widget ("Miles" button).
  - Every typed mileage and every logged service adds a MileageReadings row.
  - The app works out the daily average from those readings and estimates each mileage reminder's due date, then reschedules the date notification (see "Version 1" above).
  - A monthly "Update your mileage?" notification asks for a fresh number. In manual mode it is on by default, and the day is chosen in Settings. If the user ignores it twice, reminders show "estimate may be out of date" instead of a confident date.
  - Each service record has a mileage field, so logging a service also corrects the mileage.
- **What manual mode does not do:** no GPS, no background location permission, no trips list, and no automatic parking spot (the user can still drop a pin by hand from the Parked widget or the car's menu).
- **Labeling:** mileage in manual mode is shown as the typed number and its date ("48,250 mi, updated Mar 12"), not as "est.". Estimated due dates are always labeled as estimates.
- **Mixed households:** one car on Bluetooth and another on manual works. Each car uses its own setting.
- **Switching:** Bluetooth to manual keeps all old trips and the calibration factor. Manual to Bluetooth starts tracking from the next drive. The first typed odometer reading after the switch sets the starting point.
- **Fallback inside Bluetooth mode:** if a car on Bluetooth has no trips for a while (phone left at home, tracking blocked by battery settings), show "No trips recorded lately. Update your mileage?" and treat the typed reading as the truth.

## Planned features

Status: planned, not built yet. Each feature lists what it does, how it should work, what data it needs, and what is still uncertain.

### 1. Home screen widgets

Widgets show the most useful numbers without opening the app. The mockups are in the shared canvas under "Home screen widgets", "All widgets, dark and light" and "Photo widgets". The look is inspired by the reference screenshots: dark and monochrome, with the car as the centerpiece.

#### Widget list

| Widget | Size | Mockup board |
| --- | --- | --- |
| Photo hero | 4 by 3 | Photo widgets |
| Garage stack | 4 by 3 | Photo widgets |
| Hero | 4 by 2 | All widgets, Widgets on the home screen |
| Coming up | 4 by 2 | All widgets, Widgets on the home screen |
| Driven this week | 4 by 2 | All widgets, Widgets on the home screen |
| Oil ring | 2 by 2 | All widgets, Widgets on the home screen |
| Parked car | 2 by 2 | All widgets, Widgets on the home screen |
| Strip | 4 by 1 | All widgets, Widgets on the home screen |

Sizes in the mockups are 350 wide for a 4 column widget, 170 wide for 2 columns, and 80, 170 or 284 tall for 1, 2 or 3 rows. Real sizes depend on the phone, so build every widget to stretch.

#### Shared rules

- **One vehicle per widget.** Setting up a widget asks which vehicle, which theme (dark, light, or follow the phone) and which appearance style (see "Widget appearance styles"). Two cars means two widgets, or one Garage stack.
- **Shape:** corner radius 28, inner padding 18, Inter font.
- **Theme colors:** Stone, see the widget color table in docs/WIDGETS.md and `WidgetColors` in `lib/ui/theme/app_theme.dart`. (The first palette, with a blue map pin, is gone.)
- **Photo widgets** use a see through dark card over the wallpaper: background about 78 percent of #221D1A, a thin white border at 20 percent, muted text #D6CFC8. This is the Translucent style. Other looks (Opaque, Frosted, Liquid glass, Clear) are listed under "Widget appearance styles". Android widgets cannot blur what is behind them, so Frosted and Liquid glass are drawn imitations.
- **Status words and colors (dark):** ALL GOOD in white, DUE SOON in #FBBF24, OVERDUE in #FCA5A5, RECALL in #FCA5A5. If several apply, the most urgent wins: RECALL and OVERDUE, then DUE SOON, then ALL GOOD.
- **Mileage is labeled "est."** whenever it comes from Bluetooth trips and has not been confirmed by a real odometer reading.
- **Refresh:** widgets update when something changes (a trip ends, mileage is updated, a service is logged, a photo is saved) and on a background timer. Android limits how often a timer can refresh a widget, so do not promise live numbers.
- **Tapping:** the widget body opens the vehicle detail screen. Specific buttons and the Parked car widget open their own screens, as listed below.
- **Technical note:** Android widgets are built with native Android code, so Flutter needs a bridge to pass data and images to them. Check the current options (the home_widget package is one to look at) before building. Android refuses a widget whose images are too large, so every image sent to a widget is shrunk first.

#### Widget redesign (2026-12-09)

Seventeen more widgets were designed with exact measurements in `docs/WIDGETS.md`, with mockups in `docs/mockups/widgets_ideas.png` and `widgets_ideas2.png`. They add to the eight above. Which ones get built is not decided. `docs/WIDGETS.md` lists what is drawn and what is only proposed.

#### Widget appearance styles

Every widget can use any of these looks. The user picks one when adding the widget and can change it later from the widget's settings. The style changes only the card (background, border, highlights) and the text contrast. Layout, sizes and content stay as specified above.

Status: mockup made 2026-12-09, `docs/mockups/widgets_styles.html` and `.png` (the Hero widget in all five styles over a busy wallpaper). It is a browser drawing, so the Frosted blur is a CSS blur that a real widget cannot do; on the phone it is an imitation. The numbers below are starting values to tune on the real phone. Liquid glass over a light wallpaper has the weakest contrast of the five (white text on a pale card), so check it against the 4.5 to 1 rule on the phone.

| Style | Look | Starting values |
|---|---|---|
| Opaque | Solid card, the default and the safest to read | Fill 100 percent of the theme background, 1 px border from the theme |
| Translucent | See through tinted card, the wallpaper shows behind it | Fill 55 to 85 percent opacity (slider, default 78), border white at 20 percent |
| Frosted | Looks like frosted glass, a soft blurred version of what is behind the widget | Blurred backdrop (radius about 24), tint at 35 percent, border white at 24 percent |
| Liquid glass | Clear glass with bright edges and a soft shine | Fill 12 to 30 percent white (slider, default 18), 1.5 px rim that is brighter at the top left and fades toward the bottom right (white 70 percent to 10 percent), soft inner glow, a faint diagonal shine across the top third |
| Clear | Only text, icons and the car, no card | No fill, no border, text gets a soft shadow so it stays readable |

Options on every style:
- **Opacity** slider, where the style allows it.
- **Tint color:** neutral (follows the theme), the car's paint color, or a color the user picks.
- **Corner radius:** 28 (default), 20, or 36.
- **Text color:** automatic (light or dark, whichever reads better), or fixed light or dark.
- A **live preview** in the picker over the user's wallpaper, or over sample backgrounds if wallpaper access is not given.

How it is built, and what is honest about it:
- Android widgets cannot blur or refract what is behind them as far as I know. A real "see through glass that blurs the wallpaper" is not available. These styles are drawn pictures, so Frosted and Liquid glass are good imitations, not real glass.
- **Card as a picture.** The app draws the card background (fill, border, shine, noise) into a bitmap at the widget's exact pixel size and passes it to the native widget as its background image. The app redraws it only when the style, size or theme changes, and caches it.
- **Frosted needs a backdrop.** Two ways, and the first one needs no permission:
  1. A pre blurred backdrop built from the car photo, the paint color or a built in gradient the user picks.
  2. A blurred crop of the user's wallpaper, cut to where the widget sits. This needs wallpaper access, does not know when the user moves the widget or changes the wallpaper (so it can go stale until the next refresh), and Android's rules for reading the wallpaper have changed between versions. Check what current Android allows before building it, and fall back to Translucent plus fine noise if it fails.
- **Liquid glass** is built from layers drawn in order: the clear fill, a blurred soft glow along the inside of the edge, the gradient rim, then the diagonal shine. Keep the fill low so text stays readable, and always check contrast.
- **Readability rules:** body text must keep at least 4.5 to 1 contrast against its card. If the chosen style makes that impossible (a light wallpaper under Clear, for example), switch the text to dark automatically and add the soft text shadow.
- **Performance:** draw the bitmaps once per change, never on every refresh. Keep each bitmap within the widget image size limit (about 600 px wide, see the technical note above). Blur only while drawing the bitmap, never while the widget is updating.
- **Photo widgets** default to Liquid glass or Translucent so the car stays visible. All other widgets default to Opaque.
- **Stored per widget:** style, opacity, tint, corner radius and text color. Adding these columns needs a Drift migration.

#### Photo hero (4 by 3)

- **Top row:** vehicle nickname in capitals on the left, "Updated" time on the right.
- **Headline:** the status word (ALL GOOD, DUE SOON, OVERDUE, RECALL) in very large heavy type, two lines when it needs them, with the car picture overlapping the end of it.
- **Car picture:** the cutout of the user's own car. If there is no photo, the drawn car in the vehicle's paint color.
- **Progress row:** "Oil life" label, miles left in bold, and a thin bar. The row shows whichever service is closest to due.
- **Four quick buttons**, each with an icon and a label. Log opens Add service for this vehicle. Miles opens the Update mileage sheet. Parked opens the parking map. Recalls opens the recall list.
- **Empty states:** no photo means the drawn car. No mileage estimate yet means the progress row says "Add your mileage" and the Miles button is highlighted.

#### Garage stack (4 by 3)

- **Two vehicle cards** stacked inside one widget, each with the name, estimated mileage, a colored dot and a status line such as "Oil in 750 mi" or "All good", and a small car picture on the right.
- Tapping a card opens that vehicle. With one vehicle, use Photo hero instead.
- With more than two vehicles, show the two most urgent.

#### Hero (4 by 2)

- Vehicle name, miles to the next service in very large type, the words "to oil change" (or whichever service is next), the next reminder after it, and the car picture on the right.

#### Coming up (4 by 2)

- A heading "Civic, coming up" and the next three reminders, each with a dot (accent for due soon, grey otherwise), the service name, and miles or date on the right. Tapping a row opens that reminder.

#### Driven this week (4 by 2)

- Miles driven this week as a large number, the words "Tracked by Bluetooth", and seven bars for Monday to Sunday with today's bar in the accent color. Data comes from trips.
- If tracking is off, show "Turn on trip tracking" instead of the chart.

#### Oil ring (2 by 2)

- A ring for how much of the interval is used, miles left in the middle, the service name and vehicle below. The service shown is the one closest to due, not always oil.

#### Parked car (2 by 2)

- A small map with a pin, "Parked" with the time, and the distance from you. Tapping opens the full parking map.
- If the car is in use right now, it says "In use" with no map.
- If there is no saved spot yet, it says "No parking spot yet".

#### Strip (4 by 1)

- A small ring, the next service in bold, the vehicle and estimated mileage under it, and the next date on the right.

### 2. Recall checks

What it does: warns you when a safety recall exists for your car.

How it should work:
1. Use the free NHTSA recalls service. Look up recalls by make, model and year, and by VIN where the service supports it. Confirm the current web address and fields before building.
2. Check when a car is added, then about once a week in the background, and each time the app opens if the last check is older than a day.
3. A new recall sends a notification and appears as a red chip on the vehicle card.
4. The Vehicle detail screen has a Recalls row. It says "No recalls found, checked today" or "2 recalls", and opens a list. Each recall shows the problem, the risk, the fix, the recall number and the date.
5. Each recall can be marked as "Fixed" or "Dismissed".

Built in Phase 6 (changes from the plan above): the NHTSA recalls service answers 403 for a VIN, so recalls are by make, model and year only, and the Recalls screen has a "Check my VIN on NHTSA" button that opens NHTSA's own page for the exact answer. The check runs when a car is added, when the app opens and when it returns to the front, at most once a day per car. The weekly background check is not built yet. A new recall shows as a red "N open recalls" line on the car's Home card and on the Details tab, and as a notification that opens the list.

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

Built (Phase 9, simple version): `lib/data/backup.dart` and Settings → Backup. The file is a zip named "CarVitals backup 2026-12-09 1430.zip" with manifest.json (app, format, schema version, time, counts), database.sqlite (made with VACUUM INTO) and the receipts/ and car_photos/ folders. Settings are in the database, so they come along. Home screen widget placements are not included, because Android gives widgets new ids after a reinstall. A backup from a newer app version is refused, and an older one is upgraded by the normal migrations before anything is replaced. The last backup time is the `backup.lastAt` setting, so the BackupLog table was not needed.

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

### 8. Car photo and cutout

What it does: shows your own car in the vehicle cards and the widgets, with the background removed, like the reference screenshots.

Where the picture comes from:
1. **Camera.** Take a photo in the app.
2. **Gallery.** Pick an existing photo.
3. **Screenshots.** Pick a screenshot from the gallery, or use Android's Share menu from any app and choose this app, then pick which vehicle the picture is for.
4. **A ready made PNG with a see through background,** for example one made with Samsung's cut out tool in the Gallery. The app detects the see through background and skips the cutout step.

How it works:
1. **Crop.** A crop screen opens first. For screenshots, start the crop box on the largest area that is not the status bar, the navigation bar or text, and let the user adjust it.
2. **Cutout.** The app removes the background on the phone, so the photo does not leave the phone. Google's ML Kit has a subject cutout feature that is worth checking for this. Confirm which Flutter package or native bridge works before building.
3. **Preview.** Show the cutout on a copy of the Photo hero widget and the vehicle card. Offer "Try again", "Use without cutout" (the whole photo in a rounded rectangle), and later a small brush to erase or restore edges.
4. **Save.** Keep the original and the cutout, plus a shrunken copy for widgets (about 600 pixels on the longest side).
5. **Paint color.** Also ask for the car's color. It tints the drawn car used when there is no photo.

Photo tips shown to the user: a side or three quarter view, the whole car in the frame, landscape orientation, a plain background and good light. Dark cars in dim light cut out poorly.

Notes:
- Use photos you took or have the right to use.
- The cutout can fail when the car is the same color as its background. That is why "Use without cutout" exists.
- Later idea: blur the license plate.
- Photos are part of the backup.

### Data model additions for these features

| Table | Purpose and main columns |
| --- | --- |
| Recalls | vehicleId, campaignNumber, component, summary, consequence, remedy, reportDate, status (new, seen, fixed, dismissed), lastCheckedAt |
| ParkedLocations | vehicleId, latitude, longitude, accuracyMeters, parkedAt, note |
| MaintenanceIntervals | vehicleId, serviceType, intervalMiles, intervalMonths, enabled, isCustom, defaultMiles, defaultMonths |
| ReceiptPhotos (built in Phase 3) | serviceRecordId, filePath, addedAt (replaced the photoPath column on ServiceRecords) |
| VehicleSpecs | vehicleId, group, name, value, source (vin, epa, manual, suggested), checked, updatedAt |
| Vehicles | add drivetrain, lastRecallCheckAt, paintColor, photoOriginalPath, photoCutoutPath, photoWidgetPath |
| BackupLog | createdAt, destination, sizeBytes, success |

### Open questions for these features

- Map for the parking screen: decided, Google Maps inside the app (Phase 7 build design).
- For specs, is typing in the manual specs once per car acceptable, or is a paid data source worth looking at?
- Should backups stay manual for the first version?
- Which cutout method is acceptable if the on phone one is not good enough: a manual brush, or sending the photo to an outside service?

## Stone palette and more widgets

Status: the Stone colors are built into the app and the existing 17 widgets (2026-12-10). The 10 new widget layouts below were not built, by the user's choice. Mockups: `docs/mockups/stone_widgets_dark.html` and `.png`, `stone_widgets_light`, and `stone_widgets_home` (the widgets on a dark home screen). The same rule as before applies: build them to match the mockups, and make a mockup first for anything new.

### Palette

The user supplied four colors. The rest are values I derived, so treat them as starting points to tune on the phone.

| Token | Dark theme | Light theme | Source |
| --- | --- | --- | --- |
| card | #11120D (smoky black) | #FFFBF4 (floral white) | supplied |
| tile, strong | #565449 (olive drab) | #565449 | supplied |
| highlight | #D8CFBC (bone) | #11120D | supplied (bone), light uses smoky black |
| text | #FFFBF4 | #11120D | supplied |
| card, second level | #1C1D16 | #D8CFBC | derived |
| muted text | #A8A08F | #6E6859 | derived |
| track (empty bar) | #3A3A30 | #E6DECD | derived |
| border | #2A2B22 | #E3DACA | derived |
| attention accent | #D9894B | #B4622B | derived (the four colors have no warning color, so this one is added) |

Rules: corner radius 28 for squares, 40 for pills. Inner padding 16, or 10 to 14 on pills. Inter font. Status uses the accent only for "needs attention" (oil life low, next due bar). Everything else is bone or olive, so the widget stays calm.

### New widgets

| Widget | Size | Contents | Data |
| --- | --- | --- | --- |
| Hero | 4 by 2 | Car name, "All good" (or the status word), the next job in one line, a mileage chip, and the side view car drawn in bone | status rules from "Status rules", mileage, next reminder |
| Parts life left | 4 by 2 | Four bars with a percent: oil, tires, brakes, battery. Oil uses the accent when low | see open question below |
| Odometer | 2 by 2 | Big mileage, "miles", chip "+142 this week" | current mileage and the week's trip miles (or manual readings) |
| Spending | 2 by 2 | Total spent this year and six small monthly bars, current month in bone | sum of service record costs |
| Next up pill | 4 by 1 | Round icon, job name, "in 750 mi, about Jul 12", a thin progress bar | next reminder and its estimated date |
| Quick actions | 4 by 1 | Four round buttons: Log, Miles, Parked, Recalls | each opens its screen |
| Parked pill | 2 by 1 | Pin icon, "Parked", place and time ago | parking spot |
| Recalls pill | 2 by 1 | Shield icon, "No recalls" or the count, "Checked today" | recall check |
| Calendar | 2 by 2 | Month grid, today filled, due days ringed in the accent, count of due items | reminders by date |
| Coming up | 2 by 3 | Up to three upcoming jobs with a dot, when, name and detail | next reminders |

Taps: the body opens the vehicle detail. Buttons open their own screen as in the earlier widget list. All of them can use the appearance styles (Opaque, Translucent, Frosted, Liquid glass, Clear) from "Widget appearance styles".

### Open questions

- **Parts life left needs a rule.** Oil and brakes can come from the reminder intervals (miles or months since the last service, as a percent of the interval). Tires can use the same idea. Battery life has no data source in this app, so it would have to be an age based guess or be dropped. The mockup numbers are samples only.
- **Spending** depends on the user entering a cost for each service. With no costs it should show "Add costs to see spending".
- **Week miles** only exists from Bluetooth trips or from two manual readings a week apart. Otherwise hide the chip.

## Animation and performance

Status: built in Phase 5 except the ring, the hero transition and the map pin (nothing to attach them to yet); the frame check on the phone is still to do. The reference video the user liked could not be opened in the session that wrote this, so these are sensible defaults, not a copy of that video. When the user describes or shares frames of the animations they liked, update the timings and effects here first, then build them.

### Goals

- Every screen opens in under 300 ms and scrolls at the phone's full refresh rate (60 or 120 fps on a Samsung with a high refresh screen).
- Motion explains things (what changed, where something went). It never makes the user wait.
- Animation is off or reduced when the phone's "Remove animations" setting is on.

### Motion tokens

Use one shared file (`lib/ui/motion.dart`) so every animation feels the same. Do not write durations or curves inline in widgets.

| Token | Value | Use |
|---|---|---|
| fast | 150 ms | Button press, chip select, toggle |
| medium | 300 ms | Card enter, sheet open, tab change |
| slow | 600 ms | Gauge and progress fill, number count up |
| stagger step | 40 ms | Delay between list items on enter, capped at 8 items |
| standard curve | `Curves.easeOutCubic` | Most things entering or changing |
| emphasized curve | `Curves.easeInOutCubicEmphasized` | Screen and hero transitions |
| spring | stiffness 300, damping 25 | Slide to confirm snap back, pull to refresh |

### Planned animations

| Animation | Where | How |
|---|---|---|
| Ring and bar fill | Home hero card, Oil life, reminder progress | Animate from 0 to the value once when the screen first appears (slow, standard curve). Later data changes animate from the old value, not from 0. |
| Number count up | Miles left, health score, totals | `TweenAnimationBuilder<double>`, slow, rounded to whole numbers while it runs |
| Staggered card enter | Home and Vehicle detail lists | Fade plus 12 px upward slide, medium, 40 ms stagger, first screen load only, not on every rebuild |
| Car card to detail | Home car card to Vehicle detail | `Hero` on the car drawing or photo, emphasized curve, medium |
| Press feedback | All buttons and tappable cards | Scale to 0.97 on press down, back on release, fast |
| Status chip change | Due soon, Overdue, All caught up | `AnimatedSwitcher` cross fade, fast |
| Mark done | Reminder rows | Check draws in, row fades and collapses (medium), "Undo" snackbar for 5 seconds |
| Slide to confirm | Log service, mark done, delete | Drag the thumb past 85 percent to confirm, spring back if released early, light haptic on confirm |
| Bottom sheet | Update mileage, add service | Standard sheet slide, medium |
| Map pin drop | Where did I park | Pin drops and settles on open, medium |
| Skeleton shimmer | Anything that waits on the database or network | Grey blocks with a slow shimmer, only if loading takes more than 150 ms |

### Performance rules

1. **Build small.** Split screens into small widgets with `const` constructors. Rebuild only what changed (Riverpod `select`).
2. **Lists are lazy.** Use `ListView.builder` or slivers. Never build all rows up front.
3. **Animate cheap properties.** Prefer opacity, transform and size. Avoid animating things that force a re layout of the whole screen.
4. **Isolate heavy paint.** Wrap rings, charts and the car drawing in `RepaintBoundary`.
5. **No blur or big shadows on scrolling content.** The mockups use no shadows (see "Match the mockups exactly"), which also keeps scrolling smooth.
6. **Database off the screen thread.** Drift runs queries on a background isolate. Screens watch streams and never block on a query.
7. **Catalog loads one level at a time.** Make, then models for that make, then trims for that model. Never read all 1,086 trims at once. Seeding runs once, inside one transaction.
8. **Shrink images.** Receipt photos are resized (long edge 1600 px) and compressed before saving. The car cutout is resized to about 600 px wide. Show thumbnails in lists, with `cacheWidth` set, and the full image only on tap.
9. **Heavy work in the background.** Trip tracking, the photo cutout, CSV and PDF export and the Drive backup all run off the main isolate (or in native code) and show progress.
10. **Cold start.** Show the first frame right away and load data after it. Do not wait for the notification, Bluetooth or backup setup before the home screen appears.
11. **Release builds only for judging speed.** Debug mode is slow on purpose.

### Testing performance

- Run on the real phone in profile mode: `flutter run --profile`.
- Open DevTools, Performance tab. Scroll the home screen and open the detail screen. Look for red frames (slower than the frame budget: about 16 ms at 60 fps, about 8 ms at 120 fps).
- Targets: no red frames on Home, Vehicle detail or the history list with 500 service records. Cold start to home screen under 1.5 seconds on the user's phone. These are targets to measure, not results.
- Reduced motion: respect `MediaQuery.disableAnimations`. Show final states immediately and skip staggers and count ups.

## App name and icon

- **Name:** CarVitals. Use it as the Android app label (the text under the icon), in the app bar of the first launch screen and in exported files such as the service history PDF. The Dart package is `car_vitals`.
- **Icon:** the user's own photo of a dark car silhouette against a pale sky, with a black ground below. It is in `assets/icon/` (`icon.png`, `icon_foreground.png`, `icon_monochrome.png`), with a preview at `docs/mockups/app_icons/chosen_icon_preview.png`. The photo's source and license are not recorded here: the user supplied it, so confirm they may use it before publishing the app anywhere beyond their own phone.
- **Android rules for the final icon:** build it as an adaptive icon (a foreground layer and a background layer) so any launcher shape works. Keep the car inside the central safe area, which is about two thirds of the icon. Also provide a monochrome layer for Android themed icons. Export with `flutter_launcher_icons` or by hand.
- **Naming in docs:** the repo and folder stay `car-maintenance-tracker` until the user chooses to rename the GitHub repo. INSTALL.md still says `car_tracker`, and the user asked for it to stay untouched, so README.md is the source of truth for the project name.

## Mockup reference

The exact files are in `docs/mockups/` (see "Match the mockups exactly" at the top). The same designs are also on the shared mockup canvas as the boards "A Home" and "A Vehicle detail". The widget boards are named "Widgets on the home screen", "All widgets, dark and light" and "Photo widgets". The Photo widgets board uses the drawn car where the real photo cutout will go. The other options on that canvas (A2, A3, A4, B to I) are alternatives and are not part of this guide. A2 is the dark version of this design and A4 shows a tile grid layout, so they are good sources if you want a dark theme or a more compact home screen later.
