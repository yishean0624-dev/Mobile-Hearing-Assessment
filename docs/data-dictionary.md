# Data dictionary

Updated 2026-11-05; app 1.0.0+1. Current storage code is in `lib/core/storage/`.
The extraction preserves schema version 1 and key semantics.

## Preferences and memory

| Key/state | Type | Default / purpose |
| --- | --- | --- |
| userName | String preference / ValueNotifier | User Name; device-local display name |
| userEmail | String preference / ValueNotifier | user@example.com; no verified identity |
| language | String preference / ValueNotifier | English; lookup choice |
| globalTestHistory | List of string-keyed dynamic maps | Empty initially; full local result history |

Only an English translation dictionary exists. Missing language entries fall back
to English; missing English keys display the key. Name/email/language are saved
by saveProfile. Login/registration do not create account records, passwords, or
tokens. Logout does not clear preferences/history. Device-local does not imply encrypted.

## SQLite

Database: `hearing_test.db` in sqflite's platform database directory. Version 1:

```sql
CREATE TABLE history(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  date TEXT,
  type TEXT,
  score INTEGER,
  full_data TEXT
)
```

| Column | Stored meaning |
| --- | --- |
| id | Auto-increment row ID; not included in the decoded result map |
| date | Local formatted display date |
| type | standard or fs_test |
| score | Integer, defaults to 0 when absent on insertion |
| full_data | JSON encoding of the entire supplied result map |

Reads order by id DESC, then decode full_data. No date parsing is used for order.
Insertion uses ConflictAlgorithm.replace, but new app results have no explicit ID
and normally create rows. There is no participant/account foreign key or schema
migration. JSON/schema corruption has no recovery UI.

## Result JSON

| Field | Type | Actual meaning |
| --- | --- | --- |
| type | String | standard or fs_test; no DIN variant |
| date | String | e.g. Nov 5, 2026; device-local day, no timestamp/timezone |
| score | int | max(0,100-worse final-phase mean) |
| status | String | Good Hearing when worse <=25, otherwise Hearing Loss |
| ptaLeft / ptaRight | int | Truncated mean of all measured final-phase values *100 |
| left / right | Map<String,num> | Frequency Hz string → post-offset normalized value |
| nb_left / nb_right | Map<String,num> | FS post-offset baseline; empty in Standard |

Synthetic shape example (not participant data):

```json
{
  "type": "standard", "date": "Nov 5, 2026", "score": 60,
  "status": "Hearing Loss", "ptaLeft": 30, "ptaRight": 40,
  "left": {"1000": 0.3}, "right": {"1000": 0.4},
  "nb_left": {}, "nb_right": {}
}
```

This illustrates field types, not a complete or validated test. Frequency keys
may differ across ears/phases due to adaptive stopping. Absent frequencies are
unmeasured, not zero or automatically imputed. Values are not established dB HL.
See [algorithm](pta-algorithm.md) for exact scoring and FS differences.

## Metadata absent from current records

No record/schema version in JSON, participant/session ID, response sequence,
pre-offset threshold, no-response flag, random seed, exact timing, calibration
profile/version, stimulus checksum, device/headphones/route, system volume,
ambient measurements, protocol version, consent state, SNR, or SRT is stored.
Do not reconstruct these facts from labels or assume legacy sessions are reproducible.

Future metadata/schema evolution needs explicit migration, backward compatibility
fixtures and documentation. Keep participant identifiers and consent records in
an approved confidential system. Never stage database files, participant exports,
real emails, or private research records for GitHub/Notion. Ignore rules reduce
accidents but cannot identify sensitive data embedded in an arbitrary file.
