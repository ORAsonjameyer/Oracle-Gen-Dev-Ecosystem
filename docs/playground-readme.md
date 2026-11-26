# APEX Gen Dev Playground

Try Oracle APEX and Oracle AI Database with the included demo app and sample
documents. The playground runs in its own containers.

## Get started

Open the [Playground Quick Start](workdir/projects/howto_work_with_playground.md)
for the APEX app, APEX Builder, VS Code, and sign-in details for this
installation. Start with **Vector Search** or **RAG Search** in the demo app.

## Start and stop

In Podman Desktop, start or stop the existing playground Compose group.
Use the links in the Quick Start to reopen the app or the browser-based editor.

## Reset or uninstall

In your local agent, open this installation folder and send this prompt:

```text
Please reset APEX Gen Dev
```

Choose whether to keep the folder for reuse or uninstall it entirely.
A reset removes the playground database and model volumes.

The agent can look up the source revision in `workdir/no-clone-source.txt`.
If setup stops before the Quick Start is generated, check `workdir/logs/`.
