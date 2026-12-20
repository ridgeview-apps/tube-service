#!/bin/zsh
# Run from a Mac, then commit the file and run the Seed data workflow: tfl.gov.uk blocks GitHub's runners.

set -e

cd $(dirname $0)/..
curl --fail --silent --show-error --location \
    --output Scripts/SeedData/Data/tfl-bus-stops.csv \
    https://tfl.gov.uk/tfl/syndication/feeds/bus-stops.csv
echo "Updated Scripts/SeedData/Data/tfl-bus-stops.csv: $(wc -l < Scripts/SeedData/Data/tfl-bus-stops.csv | tr -d ' ') lines"
