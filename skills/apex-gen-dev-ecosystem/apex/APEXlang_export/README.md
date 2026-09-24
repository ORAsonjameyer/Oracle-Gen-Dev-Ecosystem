# APEXlang exports

This directory stores official APEXlang exports generated from the live APEX application.

Run `../export_apex_gendev_sql.sh` after the APEXlang application has been successfully imported and verified. Each run creates a new timestamped directory and writes the official APEXlang source there. Existing export runs are never overwritten.

The maintainable application source remains in the parent directory. Generated exports are verification and deployment artifacts, not replacements for the tracked source files.
