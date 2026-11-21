# GenDev and APEXlang Demo Guide

Use the twelve tiles on the Home illustration to guide the demo. Runtime tiles
link to working pages. Development tiles lead to an exercise in VS Code and
SQLcl using a disposable demo app. The scope is the local GENDEV playground.

## APEX GenDev

| Tile | Current coverage | Demo and acceptance |
| --- | --- | --- |
| AI Attributes | App 100 selects `LOCAL_GRANITE`. | Show the app's AI Attributes, then use a feature that inherits the app service, such as the answer action on page 8. |
| AI Agents | Page 7 uses the `rag-example` agent with a retrieval tool. The server side agent test passed. | Start the inline assistant and ask a question whose answer is in one demo document. Check that the response uses that document. |
| AI Services | The workspace service `LOCAL_GRANITE` points to llama.cpp on the private Compose network. | Show the workspace service and its model, then demonstrate a successful response from the app. |
| Natural Language | Page 7 accepts questions. A native interactive report with **Search with AI** is missing. | Add an **Orders Explorer** using the seeded `GD_ORDERS` and `GD_CUSTOMERS` data. Configure report and column context. Ask “Show only the orders for Acme Retail and put the most recent first” using an actual seeded customer name. Verify the applied customer filter and date sort against SQL. Use a prompt that does not match a built-in key phrase. |
| Build & Enhance | A generator builds app source from the specification, and the guide documents SQLcl commands. No repeatable enhancement exercise exists. | On a disposable copy, ask for one change to an existing button or report, review the APEXlang diff, validate and import it, then demonstrate the change. |
| APEX AI | Page 8 already generates a grounded answer with `APEX_AI.GENERATE` and lists its ORDS sources separately. | Ask a question about Enterprise Knowledge Governance; check the expected facts, source title and distance. The server process passed; submit the form in the UI for the full demo. |

The Orders Explorer should use [native APEX 26.2 natural language support](https://docs.oracle.com/en/database/oracle/apex/26.2/htmdb/adding-natural-language-support-to-interactive-reports.html). Keep the existing Vector Search on page 6 as a separate example of search by meaning.

## APEXlang

| Tile | Current coverage | Demo and acceptance |
| --- | --- | --- |
| Readable & Modifiable | The local app has readable `.apx` page and shared component definitions. | Show the source for a page, edit one label, and inspect a diff with only that property changed. |
| Version Control | The spec and generator are tracked. The canonical app under `workdir/projects/` is intentionally ignored. | In a disposable Git repo with a small sample app and no secrets, show a branch, commit, diff and revert. Keep the canonical app and its exports out of Git. |
| Installable | The guide and repository scripts cover validation, import and export. A fresh install has not yet passed the full acceptance workflow. | Validate and import the disposable app into an isolated target, verify it runs, then export it with SQLcl. |
| Bulk Updates | No approved demo changes several components in one pass. | Apply the same label or style rule to three sample pages. Show the three intended changes and validate the resulting source. |
| AI + DevOps Integration | Local validation and functional checks exist. No automated CI workflow was found. | Run SQLcl validation in CI on a clean sample app; show one successful change and one deliberately invalid change rejected before deployment. Keep any deployment in an isolated demo environment. |
| Enterprise Governance | The playground already separates AI networking, uses APEX Web Credentials for ORDS, and defines installation checks. A release approval flow is not demonstrated. | Require review of the demo change before promotion. Show the diff, validation result and approval, then show how to revert the change. Keep credentials, customer documents and local runtime files out of version control. |

Oracle documents review, editing, validation, version control, export and import in [Working with APEXlang](https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/working-apexlang.html). Local instructions are in the [Playground Quick Start](playground-quick-start.md).

## Implementation order

1. Add **Orders Explorer** and verify that `LOCAL_GRANITE` applies the native report filter and sort. This adds the clearest missing runtime capability.
2. Add a **GenDev Demo** page with the twelve tiles. Link runtime tiles to app pages and development tiles to the exact exercise; show which demos are ready and which still need a check.
3. Reuse one disposable sample app for the enhancement, Git, bulk edit, CI and approval exercises. Use its single change history to tell the story from first edit to release.
