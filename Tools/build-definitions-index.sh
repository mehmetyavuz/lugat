#!/bin/bash
# Builds LugatApp/LugatApp/Resources/definitions.sqlite3: a full-text index of
# every definition in gts.sqlite3 whose words are reduced to headword roots,
# for "anlamdan kelime bulma". Rerun after changing RootFinder, DefinitionTerms,
# gts.sqlite3 or autocomplete.json.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=LugatApp/LugatApp
RES=$APP/Resources
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

swiftc -O -o "$WORK/builder" \
  $APP/Core/TurkishText.swift \
  $APP/Data/Autocomplete/AutocompleteIndex.swift \
  $APP/Data/Autocomplete/RootFinder.swift \
  $APP/Data/Definitions/DefinitionTerms.swift \
  Tools/DefinitionIndexBuilder/main.swift

sqlite3 "file:$RES/gts.sqlite3?immutable=1" <<SQL > "$WORK/definitions.txt"
.mode ascii
SELECT anlam_id, anlam FROM anlam ORDER BY anlam_id;
SQL
"$WORK/builder" $RES/autocomplete.json < "$WORK/definitions.txt" > "$WORK/terms.txt"

rm -f $RES/definitions.sqlite3
sqlite3 $RES/definitions.sqlite3 <<SQL
CREATE TABLE staging(anlam_id INTEGER, terms TEXT);
.mode ascii
.import $WORK/terms.txt staging
-- Content-less: only the index is stored; the text stays in gts.sqlite3.
CREATE VIRTUAL TABLE definitions USING fts5(
  terms, content='', columnsize=0, detail=none,
  tokenize="unicode61 remove_diacritics 0"
);
INSERT INTO definitions(rowid, terms) SELECT anlam_id, terms FROM staging;
INSERT INTO definitions(definitions) VALUES('optimize');
DROP TABLE staging;
VACUUM;
SQL
sqlite3 $RES/definitions.sqlite3 "SELECT 'indexed', COUNT(*) FROM definitions_docsize" 2>/dev/null || true
ls -l $RES/definitions.sqlite3
