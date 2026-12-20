# Decisions

Why the app works the way it does, grouped by area. Code comments only cover tricks, external quirks and contracts, so product and design reasons live here.

## Stations and stops

- **Station notices:** "Exit Only" counts as a closure, along with any kind containing "closure", because it changes how people use the station, as trains not stopping does.
- **Line groups:** a station's default line group is the first by name, matching the order the groups are listed in.
- **Line chips:** the selected chip keeps its disruption badge too, so the badges don't move around as the selection changes.
- **Missing bus stops:** a stop TfL drops from its data is kept for 12 months. TfL drops stops during diversions, sometimes for a day, and the app ships its stops, so a stop removed by mistake stays missing until the next release, which can be months away. A withdrawn stop kept a while costs little.

## Nearby

- A failed location update keeps the last nearby stops, which are usually still right.

## Journey planner

- The "current location unavailable" error shows straight away. Unlike a missing field, it isn't something the user has yet to fill in.
- Recent journeys keep their order while the planner is on screen, so a journey the user selects doesn't jump to the top.

## Notifications

- **One place to manage them:** once notifications are set up, they open on the same all-lines list as Settings, wherever they're opened from. A line's screen pushed from that list goes back to it after Turn on, so several lines can be added in a row.
- **Confirmations:** Remove is confirmed, but pausing isn't: it's easily undone from the warning it brings up. Removing a line during onboarding isn't confirmed either, since nothing is saved yet and the line is one tap to re-add.
- **Paused lines** stay editable, faded, so the schedule can be set before resuming.
- **Menu copy** names the line in Pause and Resume, so they can't be mistaken for pausing every line.
- **Schedule editor:** a day's edits apply on Done, and the day screen has no Back button, so it's clear whether the edits were kept and the merged times show in the day's row once confirmed. Once there are edits, the editor can't be swiped away, which would silently throw them away; only Cancel closes it.

## Colour

- Orange flags states that need attention (any disruption, a paused line). The accent colour marks notifications as on and is used for controls. The line colour is left to the status header and the schedule card's side bar.

## Favourites

- The favourites button's copy says what it favourites (station, bus stop or line), since those screens use the same ★ and the Station screen pushes the line screen.

## Tube Service Plus

- Plus unlocks both status history and notifications, so each paywall mentions the other.

## New feature badges

- A "New" badge shows until the user taps the feature, or for 14 days from when they first saw it rather than from release, so people who open the app less often still get to notice it. Later sightings don't extend it.
