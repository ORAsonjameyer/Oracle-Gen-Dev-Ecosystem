# APEX Gen Dev in GitHub Codespaces

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem?devcontainer_path=.devcontainer%2Fgendev%2Fdevcontainer.json)

Select **64 GB of storage** if available and confirm **Create codespace**.
GitHub checks out the default branch and starts the GenDev installer automatically.

This pilot runs the playground inside a Codespace under your GitHub account.
You need a browser, access to the repository, and available Codespaces quota.
Check your [Codespaces quota and billing](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces)
before creating one. The repository-based configuration requires at least
4 cores, 16 GB of RAM, and 32 GB of storage.

Personal GitHub Free accounts include **120 core-hours and 15 GB-months of
storage per month**. A 4-core Codespace uses 4 core-hours per hour, including
setup time. The full compute quota covers 30 hours on that machine if you
have no other Codespaces usage and enough storage quota.

## Recommended for playground users

Start from GitHub's **Blank** template so the Codespace opens with an empty
project folder. The no-clone setup fetches the files it needs and creates
the app, sample data, and quick start guide inside the installation folder.

1. Open **Codespaces → Templates → Blank → Use this template**.
   [GitHub's template instructions](https://docs.github.com/en/codespaces/developing-in-a-codespace/creating-a-codespace-from-a-template).
2. Verify Docker and check the available storage in the Codespace terminal.

   ```sh
   docker info --format '{{.ServerVersion}}'
   docker compose version
   df -h /workspaces
   ```

3. Give this prompt to an agent that can run commands in the Codespace.
   Use the branch or commit you want to test in place of `main` if needed.

   ```text
   Please install APEX Gen Dev without Cloning.

   Follow the setup instructions on the main branch of
   https://github.com/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem.
   Use Docker Compose in this Codespace and install into a new folder
   under /workspaces/codespaces-blank.
   Fetch only the required files without opening a browser. Use authenticated
   read access if the repository is private. Do not clone the repository or
   download an archive. Show progress until setup succeeds or fails.
   ```

For a private repository, the connection used by the agent must have read
access to that repository. The Blank Codespace does not automatically inherit
access to GenDev from your GitHub sign-in or your computer's SSH key.
[GitHub's Codespaces access documentation](https://docs.github.com/en/codespaces/managing-your-codespaces/managing-repository-access-for-your-codespaces).
Public repository files can be fetched over HTTPS without credentials.

## Set up from a repository checkout

The button above selects the **APEX Gen Dev Playground (pilot)** configuration.
You can also select it through **Code → Codespaces → … → New with options** on GitHub.

1. Check the creation
   log or the latest `workdir/logs/install-*.log` for progress. Wait for
   **Ready for local use** before opening the playground.
2. If setup fails, inspect the log and retry from the repository root once
   the original installer has exited.

   ```sh
   sh skills/apex-gen-dev-ecosystem/env/env_install_playground.sh
   ```

## Open the playground

After the installer reports **Ready for local use**, open the **Ports** tab.
If needed, forward ports `28181` and `28443` with **Forward a Port**. Keep
both ports **Private**. Use `28181` for APEX and ORDS, and `28443` for
GenDev VS Code with its preconfigured SQL Developer and SQLcl.

| Open | Path on the forwarded address |
| --- | --- |
| APEX app | `/ords/r/gendev/apex-gendev-ecosystem/home` |
| APEX Builder | `/ords/f?p=4550:1` |
| GenDev VS Code workspace | `/?folder=/home/coder/project` |

The generated guide in `workdir/projects/howto_work_with_playground.md`
has the sign-in details. Use the forwarded addresses for browser access.

## View containers in Codespaces

The Codespace runs Docker Compose. Use Microsoft's **Container Tools** view
in the Codespaces editor to inspect containers and logs. The repository-based
configuration includes this extension.

If **Pod Manager** reports `spawn podman ENOENT`, it cannot find Podman in
the Codespace. In **Extensions**, select the gear next to **Pod Manager**
and choose **Disable (Workspace)** for this Codespace. The installation can
continue independently. For a terminal status check, run this from the
installation folder in either setup:

```sh
docker compose --env-file env.playground -f compose.yml ps
```

## First live test

The repository-checkout pilot completed installation. The Blank Codespace
confirmed Docker and Compose were available, and the no-clone test stopped
at authentication for the private repository before the installer ran.

- Confirm the installer reaches **Ready for local use**. If it stops early,
  record the stage and the latest log under `workdir/logs/`.
- Open the APEX app through the private forwarded port, sign in, and search
  for `data ownership` in **Vector Search**. In **RAG Search**, ask “What
  information should be traceable in a knowledge base?” and check the reply.
- Open APEX Builder through the same port and check that you can open App
  100 in workspace `GENDEV`. Open **GenDev VS Code** through its own private
  port and confirm the `GENDEV Playground` connection and bundled SQLcl work.

## Stop and reopen

Stop the Codespace when finished to stop using compute quota. When you
reopen it, start the existing playground containers from the installation
folder if needed:

```sh
docker compose --env-file env.playground -f compose.yml start
```

Stored Codespaces still use storage quota. Save changes you want to keep
before deleting a Codespace.

## Check disk space

If Codespaces reports low disk space after **Ready for local use**, check the
available space and what Docker is storing before adding data:

```sh
df -h .
du -sh workdir/downloads
docker system df -v
```

After the automated checks pass, the installer removes the APEX ZIP if that
run downloaded it. A pre-existing ZIP or a verified ZIP from a failed setup
stays available for reuse. In a no-clone setup, the agent removes its temporary
setup folder when the installer exits. ORDS still needs the extracted APEX
package, and the editor still needs the VSIX at startup. The ONNX model is
used to initialize a fresh database. Container images and volumes stay on disk.

In the 32 GiB repository-checkout pilot, `/workspaces` was 92% full after setup,
with 2.5 GiB free. Docker reported about 8.7 GB of playground images and
7.0 GB of playground volumes. The downloads used 1.5 GiB and `.git` used
16 MiB. The filesystem reading includes other usage in the Codespace.
For repeated use or larger uploads, choose a
[Codespace with 64 GB of storage](https://docs.github.com/en/codespaces/customizing-your-codespace/changing-the-machine-type-for-your-codespace)
if GitHub offers it.
