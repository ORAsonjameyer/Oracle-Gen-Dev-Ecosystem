# Maintain the playground

## Packages and paths

- Keep image references and versions aligned in [README](../../../README.md),
  [Compose](../../../compose.yml), and [environment settings](../../../env.playground).
  Keep the project's supported version matrix and document changes using
  authoritative Oracle or upstream sources. Do not silently upgrade the image
  backing an existing project database volume.
- Use the pinned APEX 26.2 archive in `workdir/downloads/apex/` and
  [the APEX path resolver](../env/env_resolve_apex_runtime_dir.sh). Verify the
  archive checksum and version, stage extraction under `workdir/`, and keep
  the full read-only mount. If the target is occupied, use the resolver's
  available sibling and preserve the occupied path. Never use legacy `./apex`.
- Use [the ONNX downloader](../db/db_download_onnx_model.sh) and
  [the VSIX updater](../vscode/vscode_download_sql_developer_vsix.sh).
  Mount the ONNX file read-only. Check package architecture, version, and
  available checksums. Resolve the latest public Linux VSIX from Oracle at
  install time and pass the verified selection to VS Code. Preserve older
  packages and same-name conflicts. Use the selected extension's SQLcl and
  JDK. Honor credential or terms prompts.
- Resolve paths relative to the repository, including on Windows/WSL.
  Reject symlinks or overrides that escape it. Inspect destinations before
  writing and preserve existing user content. Prefer standard input for
  read-only diagnostics. Remove unavoidable temporary scripts under
  `workdir/logs/` when done. Never commit or synchronize `workdir/`.

## Runtime topology

- Use the [installer](../env/env_install_playground.sh) for a full startup.
  It gates each service on the previous readiness check. The Compose file
  defines the services, storage, and networks.
- Keep Database Free on the app and private AI networks. ORDS depends on
  database health. Granite shares `ora_ai_network` with the database and
  `ora_editor_ai_network` with browser-based VS Code. The editor network is
  internal. Granite uses its named cache and has no host mount or published
  port. Inside the editor container, the API is at `http://llama:8080/v1`.
  The default ONNX and Granite features need no external key. Keep any later provider
  credentials in APEX Web Credentials.
- Bind browser-based VS Code to localhost. Mount only `workdir/projects/` as
  the writable workspace plus individual read-only scripts and VSIX files.
  Never mount the repo root, `.git`, all of `workdir/`, or a duplicate app.
  Keep customer home directories and the container runtime socket outside
  every service's mounts.
  Keep settings, extensions, and DBTools in named volumes. The startup
  scripts configure the `GENDEV Playground` connection and store its
  password in SQLcl's protected DBTools store.
- `db/init/` runs only for a fresh volume. Use the normal provisioning
  scripts for the vector pool and local accounts; preserve existing
  credentials during routine app imports. Never reset for a migration.

## Documentation and verification

- [README](../../../README.md) is the entry point and admin guide.
  [Quick Start](../../../docs/playground-quick-start.md) is for daily use
  and provides the template for the local VS Code copy.
  The [app specification](../apex/apex_application_spec.md) defines the
  required build and acceptance checks.
- Preserve the original story artwork and the attribution in the [repository README](../../../README.md).
  Link the original article, use meaningful alt text, and keep APEX software
  archives out of Git.
- Check Markdown links and `git diff --check`. For Compose changes, check the
  effective configuration using the project wrapper, without printing secrets.
