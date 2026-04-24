# efterlev/scan-action

GitHub Action that runs the [Efterlev](https://github.com/efterlev/efterlev) FedRAMP 20x compliance scanner against your Terraform on every PR and posts a sticky PR comment summarizing findings.

Efterlev is an open-source, repo-native compliance scanner. It produces evidence for FedRAMP 20x Key Security Indicators from Terraform source, drafts FRMR-compatible attestation JSON, and proposes remediation diffs. See [github.com/efterlev/efterlev](https://github.com/efterlev/efterlev) for the full tool.

## Quick start

Add this to `.github/workflows/compliance.yml` in your Terraform repo:

```yaml
name: Compliance scan

on:
  pull_request:
    paths:
      - '**/*.tf'
      - '**/*.tfvars'
      - '.efterlev/manifests/**'

jobs:
  efterlev-scan:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      pull-requests: write   # for the sticky comment
    steps:
      - uses: actions/checkout@v5
      - uses: efterlev/scan-action@v1
```

That's it. On every PR that touches Terraform, the action installs Efterlev, runs the scanner, and posts a sticky comment summarizing findings. The comment updates in place across re-runs — it doesn't duplicate.

## With the Gap Agent (optional)

The Gap Agent uses Claude to classify each KSI as implemented / partially implemented / not implemented, grounded in the scanner's evidence. Opt in by setting `run-gap-agent: true` and providing an Anthropic API key:

```yaml
- uses: efterlev/scan-action@v1
  with:
    run-gap-agent: true
  env:
    ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
```

If `ANTHROPIC_API_KEY` is not set, the agent step is skipped with a warning (scan still runs).

## All inputs

| Input | Default | Description |
|---|---|---|
| `target-dir` | `.` | Directory to scan, relative to the workspace |
| `baseline` | `fedramp-20x-moderate` | FRMR baseline name |
| `efterlev-version` | `latest` | Specific version (e.g. `0.1.0`) or `latest` |
| `run-gap-agent` | `false` | Run the Gap Agent after scanning (requires `ANTHROPIC_API_KEY`) |
| `fail-on-finding` | `false` | Exit non-zero if any finding is detected |
| `comment-on-pr` | `true` | Post a sticky PR comment (only on pull_request events) |
| `install-method` | `pipx` | `pipx` (default) or `container` (pulls `ghcr.io/efterlev/efterlev`) |

## Outputs

| Output | Description |
|---|---|
| `findings-count` | Total detector findings |
| `report-path` | Filesystem path to the HTML report |
| `store-dir` | Filesystem path to the `.efterlev/` provenance store |
| `has-regressions` | Always `false` at v1.0.0; reserved for the future Drift Agent integration |

The `.efterlev/reports/` directory is uploaded as a workflow artifact named `efterlev-report-{run_id}` for 30 days.

## Gating merges on findings

```yaml
- uses: efterlev/scan-action@v1
  with:
    fail-on-finding: true
```

Use sparingly. Efterlev's detectors are deliberately partial — gating on any finding before the detector library is mature risks false-positive blocks. Most teams start with `fail-on-finding: false` plus the sticky comment, then tighten once the detector set is matched to their infra.

## Air-gap / GovCloud deployment

Use the container install method when the runner cannot pip-install from PyPI:

```yaml
- uses: efterlev/scan-action@v1
  with:
    install-method: container
```

The action pulls `ghcr.io/efterlev/efterlev` rather than running `pipx install`. For fully air-gapped environments, mirror the image into your private registry and point Efterlev's config at a local LLM or Bedrock via the main tool's deploy documentation.

## What this action does not do

- **Authorization decisions.** Efterlev produces evidence and drafts, not ATOs. Human review by a 3PAO or authorized assessor is always required.
- **LLM-inference-free scanning.** The scanner is deterministic; the agent step (optional) uses an LLM. The scan by itself never calls external services.
- **Secret exfiltration.** LLM prompts are scrubbed for 7 secret families before egress; a per-scan redaction audit log is produced. See Efterlev's [THREAT_MODEL.md](https://github.com/efterlev/efterlev/blob/main/THREAT_MODEL.md).
- **Regression detection.** The `has-regressions` output is reserved for the future Drift Agent (tracked in Efterlev's post-launch work). At v1.0.0 it is always `false`.

## License

Apache 2.0. See [LICENSE](./LICENSE).

## Contributing

Source lives at [github.com/efterlev/scan-action](https://github.com/efterlev/scan-action). Issues, PRs, and design discussions welcome. Governance follows the parent project's [GOVERNANCE.md](https://github.com/efterlev/efterlev/blob/main/GOVERNANCE.md). Code of conduct: [CODE_OF_CONDUCT.md](https://github.com/efterlev/efterlev/blob/main/CODE_OF_CONDUCT.md).
