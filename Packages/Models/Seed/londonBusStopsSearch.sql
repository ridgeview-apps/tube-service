CREATE VIEW stops_search_content AS
SELECT rowid, replace(name, '''', '') AS name, replace(locality, '''', '') AS locality FROM stops;

CREATE VIRTUAL TABLE stops_search USING fts5(
    name,
    locality,
    content = 'stops_search_content',
    tokenize = 'unicode61 remove_diacritics 2'
);

INSERT INTO stops_search(stops_search) VALUES ('rebuild');
