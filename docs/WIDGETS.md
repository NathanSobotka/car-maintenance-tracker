# Widget redesign: exact specs

Status: **proposed designs, drawn but not built.** Which of these get built is decided by the user, not yet. The mockups are the source of truth. If this file and a mockup disagree, the mockup wins, then fix this file.

| Mockup | File |
| --- | --- |
| Widgets 1 to 8 | `docs/mockups/widgets_ideas.html` and `.png` |
| Widgets 9 to 17 | `docs/mockups/widgets_ideas2.html` and `.png` |
| Card styles (Hero widget in the five styles) | `docs/mockups/widgets_styles.html` and `.png` |
| The original eight widgets | `DESIGN.md`, "Widgets", and `docs/mockups/widgets_*.png` |

These add to the original eight. Nothing here replaces them unless the user says so.

## How to read the tables

Same rules as DESIGN.md, "Widgets":

- Pixel values are logical pixels, 1 mockup pixel is 1 Flutter logical pixel.
- Offsets are measured **inside the 1px border** from the top left corner of the widget. "Left 18, top 16" means 18 from the left edge and 16 from the top edge. "Right" and "bottom" are from the right and bottom edges.
- Font is Inter. "W700" means weight 700. "LS" is letter spacing. "LH" is line height.
- Sizes: 4 by 1 is 350 by 80, 4 by 2 is 350 by 170, 2 by 2 is 170 by 170, 2 by 3 is 170 by 284. Real phones differ, so build every widget to stretch, as DESIGN.md says.
- Every widget: corner radius 28 (or 20 or 36 from the style options), 1px border, content clipped to the rounded shape.
- The drawn car is the SVG in `assets/images/`, 160 by 300. A "turned" car is the box with width and height swapped, rotated 90 degrees clockwise so the nose points right, centered on the same point. When the user has a car photo, it replaces the drawn car in the same box.

## Shared look

These widgets are drawn in the **dark glass** look. The card styles in DESIGN.md ("Widget appearance styles") can replace the card background, and the theme can be light.

| Value | Dark glass | Light |
| --- | --- | --- |
| Card fill | #11120D (smoky black) | #FFFBF4 (floral white) |
| Border (1px) | #2A2B22 | #E3DACA |
| Text | #FFFBF4 (floral white) | #11120D (smoky black) |
| Muted text | #A8A08F | #6E6859 |
| Empty track | #3A3A30 | #E6DECD |
| Accent, due soon | #D9894B | #AC5A24 |
| Good | #B4BA8E (sage) | #46502C |
| Overdue, recall | #E0998A (terracotta) | #80331F |
| Route, trips, map pin | #D8CFBC (bone) | #565449 (olive drab) |
| Long term goal | #D8CFBC | #11120D |
| Drawn car body, roof | #D8CFBC, #B9B09D | #11120D, #2E2F25 |

Stone palette (2026-12-10): smoky black #11120D, olive drab #565449, bone #D8CFBC, floral white #FFFBF4, matching docs/mockups/stone_widgets_dark, stone_widgets_light and stone_widgets_home. The widget editor's Color row offers these four plus Auto. The values live in `WidgetColors` in `lib/ui/theme/app_theme.dart`. **The other mockups in this file still show the first palette (dark purple glass, blue route, amber and mint).** Their layout numbers are right, and this table replaces their colors.

Status colors for rings and dots: good is green, due soon is accent, overdue is red. If an item has no status (no reminder), use the muted text color.

Mileage is labeled "est." whenever it comes from Bluetooth trips and has not been confirmed by a typed odometer reading (CLAUDE.md rule). Mileage from GPS is always an estimate in the UI.

Tapping: the widget body opens the vehicle detail screen unless the table says otherwise.

## 1. Service health, 4 by 2 (350 by 170)

Four rings, one per tracked service.

| Element | Measurements |
| --- | --- |
| Heading | Left 18, top 14, font 13. The car's model in W700 (white), then " · Service health" in muted |
| Ring row | Top 48, full width, four columns spaced evenly (space around), padding 0 14 |
| Ring | 64 by 64, turned so progress starts at the top and runs clockwise. Circle radius 27, stroke 6, rounded ends. Track uses the empty track color. Circumference 170, so the dash offset is 170 times (1 minus the share used) |
| Number in the ring | Centered, font 16, W700, white. The percent of the interval used, 0 to 100 |
| Label | Centered under the ring, margin top 6, font 12, muted |

Sample: Oil 85 (accent), Tires 60 (good), Brakes 40 (good), Battery 98 (overdue).

Data: the percent used of each service's interval (the same progress as the Oil ring widget in DESIGN.md). Show the four most urgent services on the schedule that have been logged. A service never logged is left out. Fewer than four: center the rest. A Battery ring needs a battery interval on the schedule, which the default schedule does not have yet.

## 2. Odometer, 4 by 1 (350 by 80)

| Element | Measurements |
| --- | --- |
| Label | Left 18, top 12, the model name in capitals, font 11, W700, LS 1, muted |
| Digit row | Left 18, top 30, gap 4, items vertically centered |
| Digit tile | 30 wide by 42 tall, radius 9, fill rgba(255,255,255,0.12), 1px border rgba(255,255,255,0.16). Digit centered, font 24, W700, tabular figures |
| Comma | Between the thousands, font W700, opacity 0.5, margin 0 1 |
| Right block | Right 18, top 26, right aligned. "mi" in font 15, W700. Under it "estimated" in font 11, accent. When the mileage is a typed reading, show "typed" in muted instead |

Six digit tiles (a leading zero is shown so the width stays fixed), for example 048,250.

Data: the car's current mileage (the estimate when there is one, otherwise the newest typed reading).

## 3. Quick actions, 4 by 1 (350 by 80)

| Element | Measurements |
| --- | --- |
| Layout | One row, four items spaced evenly (space around), padding 0 14, centered vertically |
| Button | A 40 by 40 circle, fill rgba(255,255,255,0.12), 1px border rgba(255,255,255,0.20). Icon 18 by 18, 2px white stroke, round ends, centered |
| Label | Under the circle, margin top 2, font 10, muted, centered |

Order and what each opens: Log (Add service for this car), Miles (the Update mileage sheet), Parked (the parking screen), Recalls (the recall list).

Icons, 24 by 24 view box, stroke only:

- Log: `M12 5v14M5 12h14`
- Miles: `M4 16a8 8 0 1 1 16 0` and `M12 16l4-5`
- Parked: `M12 21s-6-5.3-6-10a6 6 0 0 1 12 0c0 4.7-6 10-6 10z` and a circle at 12, 11 radius 2
- Recalls: `M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z`

## 4. Car portrait, 2 by 3 (170 by 284)

| Element | Measurements |
| --- | --- |
| Card | Fill is a vertical gradient from rgba(255,255,255,0.14) at the top to rgba(16,14,24,0.80) at 70 percent down |
| Car | Not turned, nose up. Box 104 by 196, left 33 (centered), top 18 |
| Name | Left 16, bottom 44, font 24, W800, LS minus 0.5, white |
| Status pill | Left 16, bottom 16. Padding 5 vertical, 11 horizontal, fully rounded. Fill is the status color at 18 percent, 1px border the status color at 40 percent. Dot 7 by 7 radius 4, gap 6, then the status text in font 12, W600, in the status color |

Pill text: "All good", "Due soon", "Overdue" or "Recall". If several apply, the most urgent wins (same order as DESIGN.md).

## 5. Countdown, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Label | Left 16, top 14, font 12, muted. "<Service> in" |
| Number | Left 16, top 34, font 56, W800, LS minus 2, LH 1 |
| Footer | Left 16, bottom 14, font 13. The word "days" in W600 white, then " · Jan 20" in muted W400 |
| Ring | Right 12, top 14, 44 by 44, turned so progress starts at the top. Radius 18, stroke 4, rounded ends. Track uses the empty track color, progress is the accent. Circumference 113 |

The ring shows how much of the time between the last time and the due date has passed. Data: the car's next reminder that has a date (a one time reminder or a months based interval). Past due: the number shows days overdue in the overdue color and the label reads "<Service> overdue by".

## 6. Recall alert, 2 by 2 (170 by 170)

Only shown as a recall alert while there is an open recall. With none, the widget shows "No open recalls" in the same layout with the glyph in the good color and the red card replaced by the normal card.

| Element | Measurements |
| --- | --- |
| Card | Fill rgba(127,29,29,0.45), 1px border rgba(252,165,165,0.50) |
| Glyph | Left 16, top 16, 26 by 26. Shield outline with an exclamation mark, 2px stroke in the overdue color, round ends. Paths: `M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z` and `M12 9v4M12 16h.01` |
| Count | Left 16, top 56, font 20, W700, white. "1 open" or "3 open" |
| Word | Left 16, top 82, font 20, W700, white. "recall" or "recalls" |
| Hint | Left 16, bottom 12, font 11, overdue color. "Tap to review" |

Tapping opens the recall list for the car. Data: open recalls (not marked fixed or dismissed).

## 7. Spending, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Label | Left 18, top 16, font 13, muted. "Spent on the <model> this year" |
| Amount | Left 18, top 38, font 42, W800, LS minus 1.5 |
| Footer | Left 18, bottom 14, font 12. Change versus last year in the good color when lower ("↓ 12%"), the overdue color when higher ("↑ 8%"), then " vs last year" in muted. Hidden when there is no last year data |
| Bars | Right 18, bottom 14, six columns, gap 7, bottoms aligned, area 96 tall |
| Bar | Width 16, radius 6, fill rgba(255,255,255,0.20). The current month uses the accent. Heights scale so the tallest month is 76 |
| Month letter | Under its bar, margin top 4, font 10, muted (accent for the current month) |

Sample bar heights: 30, 14, 62, 22, 44, 76. Data: service record costs, the last six months including this one.

## 8. Today's drives, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Label | Left 18, top 16, font 13, muted. "Today" |
| Number | Left 18, top 36, font 42, W800, LS minus 1.5. Followed by " mi" in font 18, W600, muted |
| Caption | Left 18, top 96, font 12, muted. "3 trips · tracked by Bluetooth" |
| Timeline bar | Left 18, right 18, bottom 30, height 8, radius 4, fill rgba(255,255,255,0.14) |
| Trip segment | Height 8, radius 4, in the route color. Left and width are the share of the day from 6 AM to now, for example left 6 percent and width 14 percent. A trip still in progress uses the accent |
| Axis | Left 18, right 18, bottom 10, labels spaced between, font 10, muted: "6 AM", "12 PM", "6 PM", "Now" |

Data: today's trips for the car (test trips never count), miles with the GPS correction applied. If tracking is off, show "Turn on trip tracking" instead of the chart, as for Driven this week.

## 9. Car first, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Card | Fill is a horizontal gradient from rgba(16,14,24,0.70) on the left to rgba(16,14,24,0.15) on the right |
| Car | Drawn car box 108 by 210, left 201, top minus 20, turned (centered on 255, 85). A car photo replaces it in the same area and may be larger |
| Name | Left 18, top 16, the model in capitals, font 12, W700, LS 1, white |
| Status | Left 18, bottom 14. The status word in font 26, W800, LS minus 0.5 ("All good", "Due soon", "Overdue"). Under it, font 12, muted: "Oil in 750 mi · 48,250 mi est." |

## 10. Next service bar, 4 by 1 (350 by 80), light theme shown

| Element | Measurements |
| --- | --- |
| Title | Left 18, top 14, font 15, W700. The service, then " · <model>" in muted W500 |
| Value | Right 18, top 14, font 15, W700, accent. Miles or date left |
| Bar | Left 18, right 18, bottom 16, height 14, radius 7. Track uses the empty track color. Fill is a horizontal gradient from #FDE68A to #F59E0B (for due soon and good) or from #FECACA to #EF4444 (overdue), at the share of the interval used |

Data: the car's closest reminder, as in the Oil ring widget.

## 11. Oil gauge, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Gauge | 130 by 80 at left 20, top 20. A half circle, radius 55, centered at 65, 70 inside the gauge box, stroke 10, rounded ends. The track runs the whole half circle from the left end (10, 70) to the right end (120, 70) in the empty track color. Progress runs clockwise from the left end to the point (65 plus 55 cos t, 70 minus 55 sin t) where t is pi times (1 minus the share used). In the accent. Use the status colors for good and overdue |
| Number | Centered, top 62, font 34, W800, LS minus 1 |
| Caption | Centered, top 104, font 12, muted. "Miles until next oil change" (the service name of the closest reminder) |
| Name | Centered, bottom 14, font 13, W600 |

Sample: 85 percent used puts the progress end at (114, 45).

## 12. Checklist, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Title | Left 16, top 14, font 13, W700. "<model> checklist" |
| List | Left 16, right 16, top 42, font 13. Three rows, each 30 tall, content centered vertically, gap 8 |
| Marker | 18 by 18, radius 9. Done: fill rgba(134,239,172,0.25), 1.5px border in the good color, a check mark in font 11. Due soon: 1.5px border in the accent. Later: 1.5px border rgba(255,255,255,0.40) |
| Name | Done: normal weight. Due soon: W700. Later: muted |
| Value | Right aligned, font 12. Due soon: accent, miles or date left. Later: muted, a month or miles. Done rows show nothing |

Data: three services on the schedule: the most recently done one that is not due, then the two closest to due. Tapping a row opens that reminder.

## 13. Parked map, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Map | Full size, ground #243040. The mockup is a drawn placeholder: a road from 0, 120 to 350, 70 (stroke 14, #3B4A5E), a road from 110, 0 to 150, 170 (stroke 10, #3B4A5E), a road from 250, 0 to 270, 170 (stroke 8, #34445A). A real widget shows a real map picture of the parking spot |
| Walking route | A curve from the phone's position (45, 116) to the car (175, 86), stroke 4 in the route color, dotted (dash 1, gap 8, round caps) |
| Your position | Circle radius 7 at (45, 116), white fill, 3px stroke in the route color |
| Car pin | Halo circle radius 14 at (178, 85) in the route color at 25 percent, circle radius 9 in the route color, white dot radius 3.5 |
| Bottom shade | Left 0, right 0, bottom 0, height 62, a gradient from rgba(16,14,24,0.92) at the bottom to transparent |
| Parked | Left 18, bottom 12. "Parked 2:09 PM" in font 12, muted. Under it "0.4 mi away" in font 18, W700 |
| Button | Right 16, bottom 14. Padding 6 vertical, 12 horizontal, fully rounded, fill rgba(255,255,255,0.16), 1px border rgba(255,255,255,0.24), font 12, W600. "Walk back" |

The Walk back button opens walking directions in the Maps app (the same as Directions on the parking screen). The body opens the parking screen. If the car is in use: "In use", no map. If no spot: "No parking spot yet".

## 14. Driving streak, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Label | Left 18, top 16, font 13, muted. "This month" |
| Number | Left 18, top 36, font 40, W800, LS minus 1.5. Followed by " days driven" in font 16, W600, muted |
| Total | Left 18, bottom 14, font 12, muted. "486 mi total" |
| Grid | Right 18, top 18, seven columns of 16 by 16 cells, gap 6, four rows. The last 28 days ending today, oldest first, a row per week, Monday to Sunday |
| Cell | Radius 5. No driving: rgba(255,255,255,0.14). Under 10 miles: the route color at 45 percent. 10 miles or more: the route color. Today: the accent. Days after today: rgba(255,255,255,0.05) |

Data: trips per day for the car, calibrated miles. With tracking off: "Turn on trip tracking".

## 15. Service timeline, 4 by 2 (350 by 170)

| Element | Measurements |
| --- | --- |
| Heading | Left 18, top 16, font 13. The model in W700, then " · Oil changes" in muted (the service name) |
| Line | Left 28, right 28, top 84, height 3, rgba(255,255,255,0.20). The part up to now is the good color |
| Past dot | 14 by 14, radius 7, good color, top 78 |
| Now marker | 18 by 18, radius 9, white, a 5px ring rgba(255,255,255,0.22), top 76 |
| Next marker | 14 by 14, radius 7, 2px accent border, fill accent at 20 percent, top 78 |
| Labels | Top 104, font 11, centered under their dot, two lines: month and mileage ("Mar", "41,200"). Past in muted, "Now" in W600 white, "Next" in the accent |
| Footer | Left 18, bottom 12, font 12, muted. The interval, for example "Every 5,000 mi or 6 months" |

Sample positions (left edge of the dot): 22, 100, 176 (past), 254 (now), 312 (next). With fewer than three past services, drop dots from the left and keep the rest in place. Data: the last three records of the service on the schedule that is closest to due, and its next due mileage.

## 16. Cost per mile, 2 by 2 (170 by 170), light theme shown

| Element | Measurements |
| --- | --- |
| Label | Left 16, top 16, font 12, muted. "Cost per mile" |
| Value | Left 16, top 38, font 44, W800, LS minus 2, in the cost color |
| Detail | Left 16, top 96, font 12, muted. "$1,284 over 7,130 mi" |
| Footer | Left 16, bottom 14, font 12, W600, in the good color. "↓ cheaper than last year". Hidden without last year data |

Data: service spending this year divided by the miles driven this year (from readings and trips). Hidden until there are at least 100 miles and one cost.

## 17. Next big service, 2 by 2 (170 by 170)

| Element | Measurements |
| --- | --- |
| Label | Left 16, top 16, font 12, muted. "Next big service" (the reminder's name) |
| Value | Left 16, top 38, font 34, W800, LS minus 1. Miles left |
| Unit | Left 16, top 78, font 13, muted. "mi to 60,000" |
| Bar | Left 16, right 16, bottom 30, height 8, radius 4. Track uses the empty track color, fill in the long term goal color at the share of the way from the last big service |
| Note | Left 16, bottom 10, font 11, muted. What it covers, for example "Timing belt, coolant" |

Data: a custom reminder at a high mileage that the user sets (for example 60,000). The note is the reminder's own text. The widget is shown only when such a reminder exists.

## What these widgets need that the app does not have yet

- A battery interval on the default schedule (widget 1 Battery ring).
- A reminder with a date for "Countdown": works with a one time reminder today.
- A real map picture of the parking spot for the widget (13). Built 2026-12-10: the widget cannot embed a live Google map, so the app photographs a lite mode Google map off screen with the existing Maps key (no Static Maps API needed) and shows that picture.
- Per day trip miles for the streak (14) and today's trips (8): the data is in the Trips table.
- Spending by month (7) and cost per mile (16): the data is in service records and readings.

## Build notes

- Draw each widget in Flutter at its exact size and send it to the Android widget as a picture, with the tap targets set natively. Keep each picture at about 600 pixels wide. This is the "card as a picture" approach in DESIGN.md.
- Every widget uses one of the five card styles from DESIGN.md. The text colors above are for the dark glass look. For another style, check body text against 4.5 to 1 contrast and switch to the light column when it fails.
- Update each widget when something changes (a trip ends, mileage is updated, a service is logged) and on Android's background timer. Do not promise live numbers.

## Not drawn in a mockup

Everything above comes from the mockups except the items below. These are proposals the mockups do not show. Make a mockup of each one before building it, and do not claim it matches a mockup until then.

- The whole Light column of the shared look table, except the card fill, border, text, muted text, track, accent and good colors, which follow DESIGN.md and the two light widgets (10 and 16). The overdue color #B91C1C and the long term goal color #7C3AED in the light column are my picks.
- Widget 2: the "typed" label instead of "estimated".
- Widget 4 and 9: the "Due soon", "Overdue" and "Recall" pill and headline versions. Only "All good" is drawn.
- Widget 5: what the widget shows when the date has passed.
- Widget 6: the "No open recalls" version.
- Widget 7: the "↑" change in the overdue color.
- Widget 10: the red bar gradient (#FECACA to #EF4444) for overdue.
- Widget 14: the 10 mile cutoff between the two blue shades.
- Widget 16: hiding the widget until 100 miles and one cost.
- Widget 15: how dots move when there are fewer than three past services.
- Every empty and off state ("Turn on trip tracking" and similar), and every dark or light version other than the one drawn.
