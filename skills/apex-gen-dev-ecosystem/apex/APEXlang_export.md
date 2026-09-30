# APEXlang exports

The `APEXlang_export/` directory stores the tracked APEXlang application source and official APEXlang exports generated from the live APEX application.

Run `export_apex_gendev_sql.sh` after the APEXlang application has been successfully imported and verified. Each run creates a new timestamped child directory and writes the official APEXlang export there. Existing export runs are never overwritten.

The tracked `.apx` files in `APEXlang_export/` are the maintainable application source. Timestamped child directories are generated verification and deployment artifacts and must not replace the tracked source files.

`shared-components/ai-services.apx` is not imported by SQLcl's application compiler. A Generative AI service and Web Credential belong to the APEX workspace and must be configured separately before the AI Assistant can call a provider. The core application and local Knowledge Search do not need a provider key.
