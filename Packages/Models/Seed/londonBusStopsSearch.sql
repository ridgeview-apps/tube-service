CREATE TABLE stop_routes (
    route TEXT NOT NULL COLLATE NOCASE,
    stop_rowid INTEGER NOT NULL,
    PRIMARY KEY (route, stop_rowid)
) WITHOUT ROWID;

INSERT INTO stop_routes SELECT value, stops.rowid FROM stops, json_each(stops.routes);
