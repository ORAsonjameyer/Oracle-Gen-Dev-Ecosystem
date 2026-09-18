# `apex-playground-runtime`

## Purpose

`apex-playground-runtime` names the local platform/runtime layer of the APEX Gen Dev Ecosystem:

- Podman Desktop and Podman Compose
- Oracle Database Free
- ORDS as the web/service layer
- the locally supplied APEX distribution
- host- and operating-system-specific paths

This module is therefore more than a backend, but it is not an APEX application. The future database documentation and APEX application documentation remain separate modules.

## Platform Paths

This shared module documents the macOS and Windows host paths for the same Compose setup. The relative `./apex` path is preferred on both platforms.

| Platform | Recommended path | Note |
|---|---|---|
| macOS / MacBook | `./apex` or `/Users/<name>/GitHub/Oracle-Gen-Dev-Ecosystem/apex` | Podman Desktop uses a Linux VM. |
| Windows | `./apex` or `C:/Users/<name>/GitHub/Oracle-Gen-Dev-Ecosystem/apex` | Forward slashes are usually more robust in Windows Compose paths. |
| Windows + WSL2 | `./apex` or `/mnt/c/Users/<name>/GitHub/Oracle-Gen-Dev-Ecosystem/apex` | Run the command from the environment where the path is valid. |

The relative path `./apex` is preferred when the repository and APEX directory are cloned or extracted together. Absolute paths are only necessary when the APEX distribution is stored outside the project.

## Configuration Split

The templates intentionally live at the same level as this document:

- [`db.env`](db.env) contains database, password, and listener values.
- [`apex_app.env`](apex_app.env) contains APEX/ORDS, host-port, and platform-specific path values.
- The local, uncommitted `.env` file is the active Compose configuration.

Both files contain safe placeholders only. Real passwords belong exclusively in a local ignored configuration.
The root `compose.yml` reads `.env` from the repository root, so start with the root [`.env.example`](../../../.env.example) and use these shared templates as the modular source for its values.

## Boundaries

```text
apex-playground-runtime
├── db.env          → database configuration
├── apex_app.env    → APEX/ORDS/host paths
└── .env            → local combined runtime values
```

The resulting technical runtime is defined in the repository by [`compose.yml`](../../../compose.yml). The domain content for the database and APEX application will be added later as separate Markdown documents.
