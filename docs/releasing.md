# Releasing

There are three kinds of releases, each pinned by the next one:

| Tag                     | Contents                               | Released                  | Pinned in                                                                          |
| ----------------------- | -------------------------------------- | ------------------------- | ---------------------------------------------------------------------------------- |
| `httpyac/<version>[-N]` | standalone httpyac executables (Bun)   | automatically             | `runner/src/httpyac.rs`, with checksums                                            |
| `runner/X.Y.Z`          | `http-runner` binaries                 | automatically             | `src/lib.rs`                                                                       |
| `X.Y.Z`                 | the extension, built by Zed's registry | by merging its release MR | Zed's extension registry ([#7](https://gitlab.com/corthx/zed-ext-http/-/issues/7)) |

Versions come from the conventional commits since the component's last tag, computed by git-cliff:

- `feat` bumps the minor version, a breaking change the major, `fix`, `perf`, `security` and `docs` the patch.
- `chore`, `refactor`, `test`, `style`, `ci` and `build` don't release.
- httpyac counts the commits touching `httpyac-dist/`, the runner those touching `runner/`, the extension all the
  others. httpyac keeps upstream's version, adding a `-1`, `-2`… revision for each later release of it.
- Renovate commits updates of shipped dependencies as `fix`, and a pin update as `fix`, or `feat` for a new minor or
  major version.

## How a release runs

Every package releases the same way, from a default-branch pipeline:

1. `release:<package>` starts `.gitlab/ci/release/prepare.gitlab-ci.yml` for the package, holding the
   `release-<package>` resource group until it finishes, so a package's releases run one at a time.
2. There, `release:prepare` runs `mise run release:prepare:<package>` against the latest tags, writing the next tag and
   its notes into `.release/`, or nothing.
3. It then starts the package's own pipeline (`.gitlab/ci/release/<package>.gitlab-ci.yml`), named after the version.
   When something is due, it builds the package's files, if any, and `release:publish:<package>` creates the tag and
   the GitLab release, with the files in the generic package registry.

Pipelines take their turn in any order: one whose commits an earlier turn already released finds nothing to release.
A failed publish job can be retried. The jobs share the templates of `.gitlab/ci/release/shared.gitlab-ci.yml`, and
each package's pipeline adds what it needs.

## httpyac and the runner

They run on every default-branch pipeline. Their versions are never committed: the tag holds them. Preview locally
with `mise run release:prepare:runner` (or `httpyac`).

The httpyac release the runner pins, and its checksums in `runner/httpyac.sha256`, must exist first, or the pipeline
fails.

## The extension

Zed's registry reads the version from `extension.toml`, so it's committed, and a person decides when to release it:

1. On a clean, up-to-date default branch, `mise run release:bump:extension` commits the bump on a
   `release-extension/<version>` branch, which the MR title lint skips, and opens its MR. `--dry-run` only bumps the
   files and prints the notes.
2. Merging it changes `extension.toml`, which starts the extension's release.

The runner it pins must be released first, or the task fails.

## Who can release

- Only Developers and above can merge into the default branch and create tags.
- The release jobs use `CI_JOB_TOKEN`, acting as the user whose merge started the pipeline: the Renovate bot for the
  updates it automerges.

## What still needs a person

- **A failing pipeline**, which stops the chain where it fails. For example, when an httpyac patch no longer matches a
  new httpyac, run `mise run httpyac:patch` on Renovate's branch and adapt the patch, or drop it once upstream has fixed
  the bug.
- **Major httpyac versions**, which Renovate doesn't merge on its own.
- **The extension's releases**, started with `mise run release:bump:extension` and merged by hand.
- **The Zed registry**, which needs a PR for each extension release ([#7](https://gitlab.com/corthx/zed-ext-http/-/issues/7)).
