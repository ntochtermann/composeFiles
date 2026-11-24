# sbx-re-opencode

An OpenCode-only Docker Sandboxes (`sbx`) template image with a full AI-assisted
reverse-engineering stack preinstalled:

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
docker build -t docker.io/<namespace>/sbx-re-opencode:v1 .
docker push docker.io/<namespace>/sbx-re-opencode:v1
```

Build-time network access is needed for `api.github.com`, `github.com`, and
`registry.npmjs.org`.

## Run

```bash
sbx run opencode --template docker.io/<namespace>/sbx-re-opencode:v1
```

This template is OpenCode-only: the base image is
`docker/sandbox-templates:opencode` (which contains the OpenCode CLI), so always run it
with `sbx run opencode`. If the base lacks npm, the Dockerfile installs `nodejs`/`npm`
via apt before installing REA. Provider API keys go through `sbx secret set <KEY>` /
the sandbox proxy, never the image.

## Register REA as an MCP server inside the sandbox

Either let REA register itself:

```bash
rea setup --client opencode --yes
```

or add the server to OpenCode's config (`opencode.json`, project or global):

```json
"mcp": {
  "rea": { "type": "local", "command": "rea", "args": ["mcp"] }
}
```

(see also [mcp/rea-mcp.json](mcp/rea-mcp.json) for clients using the generic
`mcpServers` shape).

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
