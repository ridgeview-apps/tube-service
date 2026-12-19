# Decisions

Why the app works the way it does, grouped by area. Code comments only cover tricks, external quirks and contracts, so product and design reasons live here.

## Stations and stops

- **Station notices:** "Exit Only" counts as a closure, along with any kind containing "closure", because it changes how people use the station, as trains not stopping does.
- **Line groups:** a station's default line group is the first by name, matching the order the groups are listed in.

## New feature badges

- A "New" badge shows until the user taps the feature, or for 14 days from when they first saw it rather than from release, so people who open the app less often still get to notice it. Later sightings don't extend it.
