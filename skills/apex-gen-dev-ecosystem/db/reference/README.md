# Demo seed inputs

The importer uses these files from the parent of commit `b8fc285` as text
inputs to the current seed helpers.

| File | Current role |
| --- | --- |
| [`010_db_schema.sql`](010_db_schema.sql) | The business seed helper extracts the example table definitions. |
| [`030_db_sample_data.sql`](030_db_sample_data.sql) | The business seed helper adapts the sample rows; the knowledge helper extracts the eight original passage texts. |

The original SQL files are neither mounted as initialization scripts nor run
as-is by setup. Keep the two input files with the seed helpers. Do not run the
old update-on-match seed against an existing schema.
