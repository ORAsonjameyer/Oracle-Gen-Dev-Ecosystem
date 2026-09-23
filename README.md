# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

## 🧭 Guided installation for new users

You do not need to know Podman, Compose, Oracle Database, or command-line tools to get started. Say:

> Please install APEX Gen Dev

The guided setup will:

1. Ask whether you are using macOS, Linux, Windows, or Windows + WSL2, then adapt the commands and host paths.
2. Check whether Podman, Compose, containers, volumes, and required files already exist.
3. Explain the planned installation steps in plain English.
4. Ask where downloads and local files should be stored.
5. Ask for confirmation before every download, installation, or change to existing data.
6. Install missing prerequisites only after you approve them.
7. Create the local configuration and prepare the APEX directory.
8. Start the core `oraclefree` + ORDS + complete APEX environment first.
9. Verify the database health, ORDS, and APEX endpoints before continuing.
10. Only after the core runtime is healthy, offer to download the SQL Developer extension and start the optional VS Code Compose service.
11. Stop at any external prerequisite and explain exactly what is needed next.

The setup is designed to be transparent: you will always see what is about to happen before the system is changed.

## 🎥 Project video

[![The GenDev Realms](images/gendevrealms-cover.png)](videos/gendevrealms.mp4)

[▶️ Open `gendevrealms.mp4`](videos/gendevrealms.mp4)

## 🧑‍💻 Phase 2: Browser-based VS Code

The Compose stack includes an optional browser-based VS Code environment powered by [code-server](https://github.com/coder/code-server). It is a second installation phase and must be started only after the [core Database/ORDS/APEX runtime](docs/apex-developer-playground.md) is healthy and reachable. It joins the same Compose network as Oracle Database Free and ORDS, so it can be used as the development workspace for the playground.

1. Use the existing `.env` created during the core setup. If it does not exist, copy [`.env.example`](.env.example) to `.env` without overwriting another file.
2. Change `VSCODE_PASSWORD` in `.env` to a private local password.
3. Download the latest public Oracle SQL Developer for VS Code `.vsix` into the ignored `workdir/` directory:

   ```bash
   sh skills/apex-gen-dev-ecosystem/vscode/update-sql-developer-vsix.sh
   ```

4. Start the editor:

   ```bash
   podman-compose up -d vscode
   ```

5. Open <http://127.0.0.1:8443> in your browser and sign in with the configured password.

The editor is bound to localhost by default and mounts the repository at `/home/coder/project`. Its configuration and extensions are kept in the named volumes `vscode_config` and `vscode_data`. The container installs the newest matching Oracle SQL Developer `.vsix` found in `workdir/vscode/` at startup. The operational scripts and environment template are kept in the [`vscode/` resource directory](skills/apex-gen-dev-ecosystem/vscode/).

The image is pinned to `ghcr.io/coder/code-server:4.137.0-39`, checked against the official Coder container registry on 2026-09-18. This is a browser-based VS Code-compatible editor, not the Microsoft desktop application; its extension gallery is documented by the upstream project.

## 📚 Documentation

- [🧩 APEX Developer Playground](docs/apex-developer-playground.md) – GitHub adaptation of the linked Medium article
- 🗄️ Database – next separate documentation module
- 📱 APEX App – additional separate documentation module

The articles are intentionally kept separate so that each module can be extended, tested, and later supplemented with executable scripts or Compose modules independently.

## 🗂️ Local-only directories

- `workdir/` – local uploads, extracted packages, and temporary working files
- `logs/` – local validation, diagnostic, and runtime logs

Both directories are intentionally ignored by Git and must never contain committed credentials or secrets. Empty directories are not tracked by Git, so they may need to be recreated after a fresh clone.

## 📦 Supporting files

- [`compose.yml`](compose.yml) – current container definition for Database Free, ORDS, and optional VS Code
- [`.env.example`](.env.example) – example configuration without real credentials
- [`images/`](images/) – locally stored article images and source notes
- [`videos/`](videos/) – project videos, including the GenDevRealms walkthrough
- [`skills/apex-gen-dev-ecosystem/`](skills/apex-gen-dev-ecosystem/) – dedicated Codex skill
  - [`env/`](skills/apex-gen-dev-ecosystem/env/) – shared article/runtime module for macOS, Linux, and Windows
    - `apex-playground-runtime.md` – runtime-layer naming and boundaries
    - `db.env` – database configuration template
    - `apex_app.env` – APEX/ORDS/host-path template
  - [`vscode/`](skills/apex-gen-dev-ecosystem/vscode/) – browser-based VS Code resources and scripts

## 🔗 Source

The first documentation module is based on [Sonja Meyer's Medium article about the Developer Playground](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362).
