# Repository Agent Guide

This file provides guidance to AI coding agents when working with code in this repository.

## Context Loading

Load the following instruction files based on your current task:

- When working with git, commits, or branches: Read [.ai/git.md](.ai/git.md)
- When working with merge requests: Read [.ai/merge-requests.md](.ai/merge-requests.md)
- When working with issues: Read [.ai/issues.md](.ai/issues.md)
- When working with CI/CD pipelines or .gitlab-ci.yml: Read [.ai/ci-cd.md](.ai/ci-cd.md)
- When working with mise, tools, or task definitions: Read [.ai/mise.md](.ai/mise.md)

### Local Overrides

Read `AGENTS.local.md` if it exists. It is gitignored and holds rules for one working copy only.

## Code Architecture

### High-Level Structure

zed-ext-http is a [Zed](https://zed.dev/) extension that runs requests from `.http` files with
[httpyac](https://httpyac.github.io). See [docs/architecture.md](docs/architecture.md) for how the parts fit together.

**Extension:**

- `extension.toml`, `Cargo.toml`, `src/lib.rs` - The extension (Rust, built for `wasm32-wasip2`). It poses as a language
  server so Zed runs its code when an `.http` file opens, downloads `http-runner` from this project's releases, and
  starts `http-runner lsp`.
- `languages/http/` - Language config and tree-sitter queries: highlighting, injections, outline, the gutter runnables
  (`runnables.scm`) and the tasks they run (`tasks.json`). The tasks' `sh -c` snippet is shell source: it must never
  contain a single quote.

**Runner:**

- `runner/` - `http-runner`, a separate Rust crate: the CLI the tasks call (`run`, `all`, `env`, `setup`), and the
  `lsp` server that serves the environment code lenses and code actions. It downloads httpyac and verifies it against
  `runner/httpyac.sha256`.
- `httpyac-dist/` - Builds httpyac as a standalone executable with Bun. `scripts/patch-httpyac.js` patches httpyac
  before the build; each patch fails loudly when its pattern no longer matches.
- `examples/` - A demo `.http` file with matching env files, for trying the extension by hand.

**Releases** (`.gitlab/ci/release.gitlab-ci.yml`, `.gitlab/ci/release/`, `.mise/release.toml`):
`httpyac/<version>` for the httpyac executables and `runner/X.Y.Z` for the `http-runner` binaries are published
automatically from the default branch; `X.Y.Z` for the extension through a release MR prepared locally. Versions come
from conventional commits, so the commit type decides whether a change releases. The runner pins its httpyac release
and the extension its runner release; Renovate moves the pins. See [docs/releasing.md](docs/releasing.md).

**Documentation:**

- `README.md` - User-facing only: how to install and use the extension. Never document this repository or its
  processes there; that goes in `CONTRIBUTING.md`, `docs/` and `.ai/`.
- `CONTRIBUTING.md` - Entry point for contributors, linking to `docs/development.md`.

Every doc explains concepts, conventions and how to apply them, not an inventory of what currently exists (every job,
file, anchor, task or setting). Name an item only as an example or when a procedure needs it, so adding one doesn't
mean updating the docs. The files themselves are the inventory.

**Infrastructure:**

- `terraform/live/<unit>/` - OpenTofu root modules managing this project's GitLab configuration (labels, boards, bots,
  pipeline schedules), planned and applied by `.gitlab/ci/tofu.gitlab-ci.yml`. See
  [docs/infrastructure.md](docs/infrastructure.md).
- `.triage-policies.yml` - gitlab-triage's rules, which label and comment on issues and MRs from non-members. Runs from
  this project's pipeline on a schedule (`.gitlab/ci/triage.gitlab-ci.yml`).
- `renovate.json5` - Renovate's update policy. Renovate runs from this project's pipeline on a schedule
  (`.gitlab/ci/renovate.gitlab-ci.yml`); when adding a second copy of a pinned version, annotate it with a
  `# renovate:` comment. See [docs/infrastructure.md](docs/infrastructure.md#dependency-updates-renovate).

**GitHub mirror:**

GitLab is the source of truth; GitHub is a read-only push mirror. Never add anything that expects work to happen on
GitHub.

- `.github/workflows/release.yml` - On every mirrored extension tag, copies the GitLab release to GitHub.
- `.github/ISSUE_TEMPLATE/config.yml` - Sends GitHub visitors to GitLab to open issues.
- `.github/FUNDING.yml` - GitHub Sponsors link.

**Configuration:**

- `mise.toml`, `mise.<env>.toml` and `.miserc.toml` - See [.ai/mise.md](.ai/mise.md) for the full mise configuration
  guide (envs, tool placement, task organization).
- `prek.toml` - Git hooks, run by [prek](https://prek.j178.dev/) at commit time and by the CI `lint` job.
- `.rumdl.toml` / `.ryl.toml` / `tombi.toml` / `terraform/.tflint.hcl` - Linter configs for Markdown, YAML, TOML and
  OpenTofu.

## Build & Test Commands

Tasks are grouped by tool prefix (`prek:*`, `rust:*`, `httpyac:*`, `tofu:*`); `mise tasks` lists them.

**Always run `mise run prek:run:all` and confirm every hook passes before presenting an implementation for review.**
