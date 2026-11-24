# sbx-re-template

A Docker Sandboxes (`sbx`) template image with a full AI-assisted reverse-engineering
stack preinstalled:

- **Ghidra 12.1.4** (`/opt/ghidra`, `GHIDRA_INSTALL_DIR` set) — pinned because REA's
  Ghidra provider requires Ghidra 12.1.4 with a 64-bit JDK 21 (both installed).
  Ghidra 12.2+ needs Java 25 instead; bump `GHIDRA_VERSION` and the JDK together.
- **Kuna** ([Noelo-Lab/kuna](https://github.com/Noelo-Lab/kuna)) — installed as the
  `kuna` CLI (`/usr/local/bin/kuna`) and, by default (`SWAP_DECOMPILER=true`), swapped
  in as Ghidra's native decompiler binary so headless Ghidra / PyGhidra / REA decompile
  with Kuna. Revert inside a sandbox with:
  `cp $GHIDRA_INSTALL_DIR/Ghidra/Features/Decompiler/os/linux_x86_64/decompile.ghidra.orig $GHIDRA_INSTALL_DIR/Ghidra/Features/Decompiler/os/linux_x86_64/decompile`
- **REA — Reverse Engineer Anything** ([morluto/rea](https://github.com/morluto/rea),
  npm `rea-agents`) — installed globally as the `rea` CLI and MCP server. REA detects
  the Ghidra and Kuna installations above as providers; `procps` is installed because
  REA's Linux process supervisor requires a system `ps`.

The sandbox microVM has no display, so use Ghidra headless (via REA or
`support/analyzeHeadless`), not the GUI.

## Build and publish

```bash
docker build -t docker.io/<namespace>/sbx-re-template:v1 .
docker push docker.io/<namespace>/sbx-re-template:v1
```

Build-time network access is needed for `api.github.com`, `github.com`, and
`registry.npmjs.org`.

## Run

```bash
sbx run claude --template docker.io/<namespace>/sbx-re-template:v1
```

## Use a different agent (e.g. OpenCode)

The base image must contain the agent you pass to `sbx run`. Build with
`BASE_IMAGE` pointed at the matching `docker/sandbox-templates` variant and run with
that agent:

```bash
docker build --build-arg BASE_IMAGE=docker.io/docker/sandbox-templates:opencode \
    -t docker.io/<namespace>/sbx-re-opencode:v1 .
docker push docker.io/<namespace>/sbx-re-opencode:v1
sbx run opencode --template docker.io/<namespace>/sbx-re-opencode:v1
```

Available variants include `claude-code(-docker)`, `codex`, `copilot`, `cursor-agent`,
`gemini(-docker)`, `kiro`, `opencode`, and `shell` (see the
[base images doc](https://docs.docker.com/ai/sandboxes/customize/author/base-images/)).
If the variant has no npm (e.g. some minimal images), the Dockerfile installs
`nodejs`/`npm` via apt before installing REA. For OpenCode, register the MCP server in
`opencode.json` (`"mcp": {"rea": {"type": "local", "command": "rea", "args": ["mcp"]}}`)
or run `rea setup` and pick OpenCode; provider API keys go through
`sbx secret set <KEY>` / the sandbox proxy, not the image.

## Register REA as an MCP server inside the sandbox

Either let REA register itself:

```bash
rea setup --client claude_code --yes    # or: --client opencode
```

or merge [mcp/rea-mcp.json](mcp/rea-mcp.json) into the agent's MCP config
(e.g. `claude mcp add --scope local rea -- rea mcp`; for OpenCode use the
`opencode.json` `mcp` block shown above).

Then ask the agent to investigate a binary, e.g. "use REA to decompile this ELF and
explain `main`". Check readiness with `rea doctor --provider ghidra --json` (or
`--provider kuna`).

## Notes

- Keep API keys out of the image: use `sbx secret set <KEY>` so the sandbox proxy
  injects credentials at runtime. `sbx template save` captures the whole filesystem —
  never save a sandbox that handled real secrets.
- Ghidra analysis is memory-hungry; give the sandbox enough RAM (check
  `sbx run --help` for resource flags).
- Only analyze software you own or are authorized to analyze (see REA's DISCLAIMER).
  The sandbox keeps targets inside the microVM, but the legal boundary is yours.
