# APEX Gen Dev in GitHub Codespaces

This pilot runs the playground inside a Codespace under your GitHub account.
You need a browser, access to the repository, and available Codespaces quota.
The configuration selects machines with at least 4 cores, 16 GB of RAM, and
32 GB of storage. Check your [Codespaces quota and billing](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces)
before creating one.

## Set up the playground

1. In GitHub, open **Code → Codespaces → … → New with options**. Choose the
   branch containing this guide and the **APEX Gen Dev Playground (pilot)**
   configuration. Create the Codespace and wait for its editor to open.
2. Open the terminal in the Codespace's repository root and run the existing
   installer. Its progress appears in the terminal.

   ```sh
   sh skills/apex-gen-dev-ecosystem/env/env_install_playground.sh
   ```

3. After the installer reports **Ready for local use**, open the **Ports** tab.
   Keep both forwarded ports **Private**. Open **APEX and ORDS** on port
   `28181` and use the paths below on its forwarded address. Open **GenDev VS
   Code** on port `28443` for the project's preconfigured SQL Developer and SQLcl.

   | Open | Path on the forwarded address |
   | --- | --- |
   | APEX app | `/ords/r/gendev/apex-gendev-ecosystem/home` |
   | APEX Builder | `/ords/f?p=4550:1` |
   | GenDev VS Code workspace | `/?folder=/home/coder/project` |

   The generated guide in `workdir/projects/howto_work_with_playground.md`
   has the sign-in details. Use the forwarded addresses for browser access.
   The installer checks the services using their internal loopback addresses.

## First live test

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
reopen it, start the existing playground containers if needed:

```sh
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh start
```

Stored Codespaces still use storage quota. Save changes you want to keep
before deleting a Codespace.
