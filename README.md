# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

## 🧭 Guided installation for new users

You do not need to know Podman, Compose, Oracle Database, or command-line tools to get started. Say:

> Please install APEX Gen Dev

The guided setup will:

1. Check your operating system and current environment.
2. Check whether Podman, Compose, containers, volumes, and required files already exist.
3. Explain the planned installation steps in plain English.
4. Ask where downloads and local files should be stored.
5. Ask for confirmation before every download, installation, or change to existing data.
6. Install missing prerequisites only after you approve them.
7. Create the local configuration and prepare the APEX directory.
8. Validate and start the Compose environment.
9. Verify the database, ORDS, and APEX endpoints.
10. Stop at any external prerequisite and explain exactly what is needed next.

The setup is designed to be transparent: you will always see what is about to happen before the system is changed.

## 🎥 Project video

<video controls width="100%">
  <source src="videos/gendevrealms.mp4" type="video/mp4">
  Your browser does not support embedded video. [Open the MP4 file directly](videos/gendevrealms.mp4).
</video>

[▶️ Open `gendevrealms.mp4`](videos/gendevrealms.mp4)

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

- [`compose.yml`](compose.yml) – current container definition for Database Free and ORDS
- [`.env.example`](.env.example) – example configuration without real credentials
- [`images/`](images/) – locally stored article images and source notes
- [`videos/`](videos/) – project videos, including the GenDevRealms walkthrough
- [`skills/apex-gen-dev-ecosystem/`](skills/apex-gen-dev-ecosystem/) – dedicated Codex skill
  - [`env/`](skills/apex-gen-dev-ecosystem/env/) – shared article/runtime module for macOS and Windows
    - `apex-playground-runtime.md` – runtime-layer naming and boundaries
    - `db.env` – database configuration template
    - `apex_app.env` – APEX/ORDS/host-path template

## 🔗 Source

The first documentation module is based on [Sonja Meyer's Medium article about the Developer Playground](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362).
