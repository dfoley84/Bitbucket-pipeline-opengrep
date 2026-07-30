# OpenGrep PR SAST Scan — Bitbucket Pipe

A custom Bitbucket Pipe that runs an [OpenGrep](https://github.com/opengrep/opengrep) Static Application Security Testing (SAST) scan against pull request diffs and posts inline code review comments directly on the PR for each finding.

---

## How It Works

1. **Diff detection** — When triggered on a PR, the pipe fetches the destination branch and computes the merge-base commit so only changed files are scanned (configurable).
2. **SAST scan** — `opengrep scan` runs against the repository using the configured rule packs, writing results to `opengrep-results.json`.
3. **PR comments** — `pr_comment.py` reads the JSON output and posts an inline Bitbucket comment at the exact file + line for each finding, skipping any comment that already exists (safe to re-run).
4. **Exit code** — The pipe exits non-zero when findings are present and `FAIL_ON_FINDINGS` is `true`, causing the pipeline step to fail.

---

## Prerequisites

- Bitbucket Pipelines enabled on your repository.
- A Bitbucket **HTTP Access Token** (repository or workspace level) with **Pull Requests: Read & Write** permission.
- The token stored as a **secured repository variable** named `BB_TOKEN`.

---

## Usage

Add the pipe to a pipeline step that runs on pull requests:

```yaml
pipelines:
  pull-requests:
    '**':
      - step:
          name: OpenGrep SAST Scan
          script:
            - pipe: docker://davefoley/bitbucket-opengrep:latest
              variables:
                BB_TOKEN: $BB_TOKEN
                OPENGREP_CONFIG: "p/secrets p/owasp-top-ten"
                FAIL_ON_FINDINGS: "true"
                SCAN_CHANGED_FILES_ONLY: "true"
```

---

## Variables

| Variable | Required | Default | Description |
|---|---|---|---|
| `BB_TOKEN` | **Yes** | — | Bitbucket HTTP Access Token used to authenticate API calls and clone the repository inside the pipe container. Store as a secured pipeline variable. |
| `OPENGREP_CONFIG` | No | `p/secrets p/owasp-top-ten` | Space-separated list of OpenGrep rule packs or config paths (e.g. `p/python p/secrets`). Each value is passed as a separate `--config` argument quick start on semgrep rules `https://semgrep.dev/explore`. |
| `FAIL_ON_FINDINGS` | No | `true` | Set to `false` to post comments without failing the pipeline step when findings are present. |
| `SCAN_CHANGED_FILES_ONLY` | No | `true` | When `true` and running on a PR, only files changed relative to the destination branch merge-base are scanned. Set to `false` to scan the entire repository. |

---

## Docker Image

The pipe runs from the image `docker.io/davefoley/bitbucket-opengrep:latest`, built from the `Dockerfile` in this repository.

The image is based on `python:3.14-slim` and includes:

- `git` — required for fetching the destination branch and computing the merge-base.
- `opengrep` CLI — installed via the official install script.
- Python dependencies (`requests`, `bitbucket-pipes-toolkit`) — installed with `uv` into a virtual environment.

### Building the image locally

```bash
docker build -t davefoley/bitbucket-opengrep:latest .
```

### Pushing to Docker Hub

```bash
docker push davefoley/bitbucket-opengrep:latest
```

---

## Repository Structure

```
.
├── Dockerfile          # Container image definition
├── pipe.sh             # Pipe entrypoint: sets up git auth, computes baseline, orchestrates scan
├── pipe.yml            # Pipe metadata and variable definitions
├── run_scan.sh         # Invokes opengrep scan and writes exit code to opengrep_exit_code.txt
├── pr_comment.py       # Reads opengrep-results.json and posts inline Bitbucket PR comments
├── pyproject.toml      # Python project / dependency definition (uv / hatchling)
└── README.md
```

---

## Development

### Install Python dependencies

```bash
uv sync
```

### Lint / test locally (without Bitbucket context)

Set the required environment variables and run the scripts directly:

```bash
export BB_TOKEN=<your-token>
export BITBUCKET_WORKSPACE=<workspace>
export BITBUCKET_REPO_SLUG=<slug>
export BITBUCKET_PR_ID=<pr-id>
export OPENGREP_CONFIG="p/secrets"
export FAIL_ON_FINDINGS="false"
export SCAN_CHANGED_FILES_ONLY="false"

bash pipe.sh
```

---

## License

See [LICENSE.txt](LICENSE.txt).
