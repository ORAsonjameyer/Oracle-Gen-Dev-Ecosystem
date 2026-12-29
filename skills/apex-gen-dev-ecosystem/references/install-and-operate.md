# Install and operate the playground

## Authorization and preflight

- An install request authorizes project downloads, local setup, and starting,
  diagnosing, and making non-destructive repairs to this project's four
  services while setup is in progress. Use the defaults without routine
  confirmation or a provider choice. Editing docs or preparing config alone
  does not authorize runtime changes.
- Ask only for external-file access, destructive actions, unresolved overwrite
  conflicts, a credential or terms prompt, or a genuine blocker. Platform
  approvals still apply. Group project runtime actions and follow-up checks
  into as few requests as possible.
- Inspect the README, `compose.yml`, and `env.playground` at the project root. Check Git status
  when working in a checkout. Detect the host platform and architecture. Use the
  active Podman setup and installed Compose provider. Fall back to an
  installed Docker Compose environment if Podman Compose is unavailable.
  If neither is usable, ask the user to make a runtime available. Never
  install tooling or initialize or switch a machine or runtime connection.
- Use [maintenance guidance](maintain-playground.md#packages-and-paths) for
  package and mount conflicts. Let Compose report actual port conflicts;
  choose a free project port without stopping unrelated services.

## Install without cloning

Start in a local agent session with shell access to `/tmp/GenDev/`, an active
Compose runtime, and read access to the GitHub repository. Retrieve instructions
and individual files in the background. Use public HTTPS for a public
repository or an existing authenticated GitHub connection for a private one.
Do not run `gh repo clone` or `git clone`, even into a temporary or sparse
checkout. GitHub CLI installation is unnecessary. If individual file reads
are unavailable, report the access blocker instead of falling back to a clone.
For a private repository, confirm the connection can read its files. If GitHub
returns 404, verify the account's access and the requested ref. If the
connection needs authorization, let the user complete GitHub's sign-in
prompt. Once authorized, resume background file retrieval through the
connection. The sign-in window is for the user only. Keep repository
navigation, reading the guide, and installation out of the browser.

Resolve the requested branch, tag, or commit once, using the default branch
when none is specified. Read `AGENTS.md`, the project and application skills,
and their referenced instructions directly from that commit on GitHub.
Keep these instructions in the agent's context. Fetch individual files from
that commit. Do not clone the repository, download an archive, or copy the
entire skill directory. Preserve each file's path relative to the repository
root within the designated destination.

| Destination | Path |
| --- | --- |
| Installation folder | `compose.yml`, `env.playground`, `playground_env/db/init/*.sql`, `playground_env/vscode/*.sh` |
| Installation folder | Use the repository's `README.md` at the root, adapted as described below. Preserve an existing `README.md`. |
| Temporary setup folder | Under `skills/apex-gen-dev-ecosystem/` fetch `env/*.sh` except `env_reset_playground.sh`, and `env/*.py` |
| Temporary setup folder | Under `skills/apex-gen-dev-ecosystem/` fetch `apex/*.py`, `apex/*.sql`, `apex/apex_import_application.sh` |
| Temporary setup folder | Under `skills/apex-gen-dev-ecosystem/` fetch `db/*.sql`, `db/db_download_onnx_model.sh`, `db/ords/*.sql`, `db/ords/*.py`, `db/seed/*.py`, `db/reference/*.sql`, `vscode/vscode_download_sql_developer_vsix.sh` |
| Temporary setup folder | `docs/playground-quick-start.md`, `images/gendevrealms-modern.png`, `images/apex-app/apex-gendev-ecosystem-logo.png`, `images/apex-app/icons/*.png` |

Fetch only the listed files and referenced setup instructions. Skip the
`videos/` directory, including `videos/gendevrealms.mp4`.

The [Codespaces starter](../../../codespaces-starter/.devcontainer/install.py)
automates this staging workflow for the public repository. Update its file
list when an installer dependency or a Compose bind mount changes.

Keep the repository README's headings, prompt table, and code blocks.
Adapt the copy for the no-clone layout:

- Link `docs/playground-quick-start.md` to the generated local guide at
  `workdir/projects/howto_work_with_playground.md`.
- Remove the cover's video link and any standalone video links from the
  installed README. Keep the image and point it at
  `workdir/gendevrealms-modern.png`. The installer copies the cover from
  the temporary setup folder and preserves any existing cover file.
- Keep links to files present in the installation, including `env.playground`,
  and keep external URLs and page-local anchors as written. Point other
  repository-relative links to the source repository on GitHub at the
  resolved commit. Use `blob/<commit>/<path>` for files and
  `tree/<commit>/<path>` for directories, preserving heading fragments.

Create the temporary setup folder separately, for example with
`mktemp -d "${TMPDIR:-/tmp}/gendev-setup.XXXXXX"`. It must be outside the
installation folder. Before running the installer, record the credential-free
repository URL and resolved commit in the installation's
`workdir/no-clone-source.txt`, one value per line. If a record already exists,
keep it and verify that it describes this setup.

Create a unique directory under `/tmp/GenDev/` for each fresh setup, for example
with `mktemp -d /tmp/GenDev/playground.XXXXXX` after creating the parent.
Preserve existing files and keep `Documents` outside the workflow. Ensure the
active runtime can bind-mount the host directory before starting services.
On macOS, `/tmp` resolves to `/private/tmp`. If the active runtime cannot see
the folder, report the mount limitation and use another shared path only when
the user selects it.

Keep GitHub credentials in the user's existing authentication mechanism.
Once all files are present, run the existing installer with the two
absolute paths selected above:

```sh
APEX_GENDEV_INSTALL_ROOT="$INSTALL_DIR" \
  sh "$SETUP_DIR/skills/apex-gen-dev-ecosystem/env/env_install_playground.sh"
```

Remove the temporary setup folder created for this attempt as soon as the
installer exits, including on failure. After successful verification, the
installer also removes the APEX ZIP if it downloaded it during this run.
Keep the extracted package, other runtime files, and logs for use or retry.
The Oracle APEXlang basic references are downloaded separately into
`workdir/projects/apexlang-references/`, not the temporary setup folder. Keep
them after staging cleanup so Cline can read them through the VS Code
workspace. The installed selection is version-matched and records its source
revision; it is not the complete Oracle skill.
The installation folder holds the Compose files and
`workdir/`, where the installer builds App 100. Podman Desktop can start and
stop the existing containers using those local files and volumes. For reset,
reinstall, or other maintenance, retrieve the applicable helpers from the
installed revision unless the user requests an update. Preserve all
pre-existing files. The host may clean up installations under `/tmp`.
Use a persistent shared path if the user chooses to keep the workspace.

## Installation and diagnosis

1. Run [the installer](../env/env_install_playground.sh). Use the complete
   Database Free image with Oracle TEXT and the pinned APEX package.
2. Start the database and wait for the Compose health check. Verify the
   in-database ONNX model and 128 MiB vector pool. If the pool
   needs a restart, restart only the project database and check health, logs,
   and active CDB/PDB values without replacing the volume.
3. Start ORDS. Use the [readiness helper](../env/env_wait_readiness.sh) to
   check ORDS and APEX Builder. Require APEX 26.2 to be `VALID` in `FREEPDB1`.
4. Start VS Code. Require the editor endpoint, the SQL Developer extension
   and its bundled SQLcl. A fresh VS Code volume installs Cline and prepares
   its local Qwen endpoint for both modes. The value `local` is a non-secret
   placeholder needed by Cline, not a provider API key. Preserve existing
   Cline settings and report the Cline UI test separately from API readiness.
5. Start the local Qwen service. From the database container, wait for
   the llama.cpp health endpoint and confirm the configured model ID.
6. Once all four services are ready, provision the `GENDEV` APEX workspace
   and guide and prepare the AI service. Follow the [APEX skill](../apex/SKILL.md)
   to generate and import App 100 with its data model. The importer seeds
   examples, checks HNSW before and after, and verifies protected ORDS retrieval.
7. Normal installation ends with **Ready for local use** only if the
   automated checks pass. Use the [installation summary](#installation-summary).

Show a ten-cell progress bar with stage and percentage in user-facing updates.
Stay with the installer until it succeeds or fails. At 56%, the ORDS endpoint
has responded. At 57%, both endpoints have responded and the installer checks
the APEX registry status. During long waits, show the elapsed time and latest
verified milestone in chat.
Use the host language if known. Keep timeouts, retry progress, download
versions and checksums, image digests, and redacted results in a unique,
append-only log under `workdir/logs/` via [the log helper](../env/env_log_event.sh).
Never log passwords, authorization tokens, cookies, or session IDs.

Use `env_run_compose.sh ps` and scoped `logs <service>` for diagnostics.
For SQL Developer and bundled SQLcl, use [the inspector](../vscode/vscode_inspect_sql_developer.sh).
Reuse checks that passed in the current attempt and retry only the failed or
stale stage. Verify any new health command exists in the image.

### VPN and proxy troubleshooting

If a repository file, package, container image, or model fails to download,
check the failing host and error in the environment making the request. This
may be the local shell, the container runtime, a service container, or the
Codespace. Check repository permissions first for a private GitHub `404`.
Treat a `403` by itself as inconclusive. A proxy block page, proxy
authentication error, or a recurring DNS, timeout, or TLS error can justify
asking about network access after checking for simpler causes.

If a local download is still blocked or unreachable and a VPN or proxy could
explain the error, ask once in the user's language. Include the hostname and
the observed error. Only say the VPN caused the failure if the evidence
confirms it. For example:

> I couldn't download the package from `<host>` (`<error>`). Are you connected
> to a corporate VPN or proxy? If so, is there an approved proxy or network
> configuration that lets this environment reach `<host>`?

YubiKey authentication and download connectivity are separate checks. In
Codespaces, investigate the Codespace network for downloads made there. The
user's local VPN is relevant to reaching the Codespace from their machine.
Use the approved network configuration and retry the failed step. Keep TLS
verification enabled and leave VPN and proxy settings under the user's control.

## Installation summary

Use this list in order, with one bullet per line. Fill in the paths and URLs
from the current run and localize the labels to the user's language. Send
users directly to the APEX app or the browser-based VS Code workspace.
Keep the host installation directory for maintenance.
Include the fixed playground demo password in the successful local setup
reply. Keep installation logs and progress updates redacted.

```markdown
- **APEX app:** <app URL>
- **APEX Builder:** <builder URL>
- **APEX Builder sign-in** — Open the Builder link, enter workspace `GENDEV`, username `GENDEV`, and password `ChangeMe_VSCode_12345`, then select **Sign In**.
- **VS Code:** <workspace URL printed by the installer>. Sign in with password `ChangeMe_VSCode_12345`.
- **Playground Quick Start:** <local guide link>
- **Installation folder:** `<absolute host path>`
- **Installation log:** `<log path>`
```

Below the list, summarize the checks that passed. Report full acceptance
and the official export separately if they are still pending.

End a successful installation summary with this optional next step in the
user's language:

> To build your own APEX apps after setup, you can download and use the
> public Oracle APEXlang skill.

## Reset

Only run [the reset script](../env/env_reset_playground.sh) after an explicit
reset request. Resolve the installation first, even if the current agent
workspace is an unrelated folder:

1. Use the installation folder explicitly named by the user or already known
   from the session. Otherwise check the current workspace. If it is unrelated,
   check only the direct installation folders under `/tmp/GenDev/`
   (`/private/tmp/GenDev/` on macOS). A candidate has `compose.yml`,
   `workdir/`, and `env.playground` either at the root or, in older
   installations, at `skills/apex-gen-dev-ecosystem/env/env.playground`.
   Apply platform access controls to that directory. If no target is verified,
   or several candidates remain, ask for the installation folder.
2. Use the installed reset helpers when all three are already available and
   match the layout. Keep an older installation's environment file in its
   original location. When helpers are missing in a no-clone installation,
   read `workdir/no-clone-source.txt`. An
   installation created before that record was introduced can use the source
   commit from its setup session or a ref explicitly supplied by the user.
   If neither is known, ask for the setup ref. Use authenticated GitHub reads
   for the guidance and fetch the helpers from the installed revision.
   Fetch `env_reset_playground.sh`, `env_run_compose.sh`, and
   `env_resolve_apex_runtime_dir.sh` from
   `skills/apex-gen-dev-ecosystem/env/` into the matching paths inside the
   installation folder. Preserve existing files. Keep the local Compose
   file and environment settings that belong to the installation.
3. Before reset, check only the selected Compose project's containers. When
   containers exist, verify that the VS Code workspace mount belongs to the
   selected folder's `workdir/projects/`. Several folders can have the same
   Compose project name. If ownership of the runtime resources cannot be
   established, stop and report the conflict. If sandboxing blocks access to
   the Podman socket, request permission to retry the read-only project check
   before treating the existing Podman environment as unavailable.
4. For a verified no-clone installation, offer the choice below before
   running the reset script. From the selected installation folder, run
   `sh skills/apex-gen-dev-ecosystem/env/env_reset_playground.sh`. When
   keeping the installation folder, clean up only the helper files and
   directories fetched for this attempt.

### Reset and keep the installation folder

Obtain separate answers in this order:

1. Delete old logs?
2. Delete the generated canonical app source?
3. Delete downloads, including the APEX package?

Enter means no. Wait for all three choices and never supply or infer answers.
Reset removes only this project's containers, networks, and volumes, including
the database and local model cache. The installed app goes with the database
volume. Only the selected local categories are cleaned. Preserve the new log,
other workspace projects, SQL exports, the guide, legacy `apex/`, images,
and repository files. Installation never performs a reset automatically.

### Uninstall a no-clone installation

Offer **Delete the entire no-clone installation folder** alongside **Reset
and keep the installation folder**. Show the exact absolute path and explain
that uninstall removes the project's containers and volumes and deletes
everything in that folder, including user files, downloads, and all logs.
The reset request alone does not authorize removal of the folder. Proceed
only after the user explicitly confirms the displayed path and choice.

Use this option only for a verified, dedicated no-clone installation
directory. Check that the target itself is a real directory and that the
path is neither a checkout nor a shared parent such as the user's home or
`/tmp/GenDev/`. If the directory's identity changes, stop and verify it again.
Run the existing reset script first with three `n` answers so local files
stay available until runtime cleanup has succeeded. If the reset fails,
keep the directory and report the failure. After success, switch to the
parent directory and remove only the confirmed installation directory.
Apply platform approvals for deletion. Verify the directory is gone before
reporting completion. The reset log is removed with the directory.
