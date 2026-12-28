# External AI provider: implementation requirements

Status: **not implemented**. The installation workflow currently supports the
local Granite service only. Do not present an external provider as a working
installation option until its end-to-end checks below pass.

## Choice before downloads

For a fresh, interactive installation, ask once before pulling model images or
starting services:

> **Already have an API key?**
>
> **1. Use my own API key**  
> If you have an API key from OpenAI, Anthropic, or another supported AI
> provider, you can use it instead of the included local model. Your requests
> and any context you include will be sent to that provider, and API usage may
> incur costs.
>
> **2. Use the included local model**  
> No account or API key is required.
>
> **Reply with 1 or 2.**

Only offer provider choices that have passed the tests for this playground.
For noninteractive installations, require an explicit supported selection or a
documented local default; never infer or reuse an external credential. The
selection must apply consistently to clone, no-clone, and Codespaces paths.

## Separate the assistant from the model provider

Continue using an OpenAI API key is Continue with an OpenAI model; it is not
the Codex application or extension. Codex is a separate coding assistant with
its own installation, authentication, and environment compatibility. Do not
claim that an OpenAI API key installs or configures Codex, or that configuring
Codex automatically configures an APEX Generative AI Service. Assess Codex
support for the actual browser-based code-server environment before offering
it. Do not treat a ChatGPT or Claude subscription as an API key.

For the API-key path, the selected provider must be configured and verified
independently in APEX and in Continue. If a provider works in only one, report
that limitation and do not claim that both application and editor are ready.

## Required behavior

- Choice 1 must not pull the `llama` image, start the `llama` service, download
  Granite, or run local-model readiness checks. Database, ORDS/APEX, VS Code,
  and the database ONNX embedding model remain available.
- Collect the credential through a masked local prompt or another explicitly
  supported secure mechanism. Never request it in chat or expose it in command
  arguments, repository files, generated APEXlang, shell history, installer
  output, logs, or diagnostics. Restrict its lifetime and access.
- Configure APEX and Continue separately. Use supported APEX Web Credentials,
  narrowly scoped network ACLs and verified TLS for the chosen endpoint. Use
  the Continue version's supported secret mechanism; do not assume plaintext
  editor configuration is a protected secret store.
- The installed Continue 2.0.0 extension includes an encrypted storage helper
  whose encryption key is held through VS Code's SecretStorage, and editor-side
  `readSecrets` and `writeSecrets` methods. These code observations alone do
  not establish that model API keys can be supplied and reused through that
  helper in code-server. Verify the actual model-secret path, persistence, and
  isolation with a synthetic secret before relying on it.
  Continue's documented local `.env` mechanism stores its value in plaintext;
  replacing an input placeholder after APEX provisioning would leave Continue
  without a credential unless it has an independent persistent secret store.
- The generated app, its AI agent, installation checks, and source/metadata
  contract must consistently reference the chosen service. Preserve existing
  user sources and services; do not silently overwrite or bypass a conflict.
- Validate the chosen provider and model with an actual supported request.
  Handle invalid credentials, network and TLS failures, and quota errors
  without exposing secrets or silently falling back to another provider.
- Explain provider, model, and API-key requirements, data transfer, and possible
  costs neutrally for both individual and organizational users. Link to the
  provider's official key setup. Never publish internal policy details.
- Preserve the local option and its current readiness and verification gates.

## Acceptance before enabling

1. Verify interactive and noninteractive selection, invalid choices, and
   secret redaction using synthetic test credentials.
2. With a controlled test provider, verify the external path does not pull or
   start `llama`, including after retries and in no-clone/Codespaces setup.
3. Validate and import a fresh app; verify its APEX service, agent assignment,
   credential reference, and database-to-provider connection through supported
   APIs. Test invalid key and unavailable provider behavior.
4. In Continue, exercise a real file-reading and proposed-edit workflow. Check
   that credentials are not exposed and that edits are reviewable. Validate the
   result using SQLcl; restore the test fixture without touching user files.
5. Test the original local installation and each supported external provider
   end to end. Record functional and visual results separately. Do not claim
   that any provider is supported based on a configuration or mock alone.
