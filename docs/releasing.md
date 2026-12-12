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

1. `release:prepare:<package>` writes the next tag and its notes into `.release/`, or nothing.
2. `release:<package>` starts the package's child pipeline (`.gitlab/ci/release/<package>.gitlab-ci.yml`), named
   after what it releases.
3. When something is due, the child builds the package's files, if any, and `release:publish:<package>` creates the
   tag and the GitLab release, with the files in the generic package registry.

Publishing refuses to run from a pipeline that's no longer the latest for that package, and a failed publish job can
be retried. The jobs share the templates of `.gitlab/ci/release/shared.gitlab-ci.yml`, and each child adds what its
package needs.

## httpyac and the runner

They run on every default-branch pipeline. Their versions are never committed: the tag holds them. Preview locally
with `mise run release:prepare:runner` (or `httpyac`).

## The extension

Zed's registry reads the version from `extension.toml`, so it's committed, and a person decides when to release it:

1. On an up-to-date default branch, `mise run release:bump:extension` bumps the version, or says there's nothing to
   release.
2. Commit the bump as `chore(release): Release X.Y.Z` on the `release` branch, which the MR title lint skips, and
   open its MR.
3. Merging it changes `extension.toml`, which starts the extension's release.

The runner it pins must be released first, or the task fails.

## Who can release

- Only maintainers can merge into the default branch and create tags.
- The release jobs use `CI_JOB_TOKEN`, acting as the user whose push started the pipeline: no bot is involved.

## What still needs a person

- **A failing pipeline**, which stops the chain where it fails. For example, when an httpyac patch no longer matches a
  new httpyac, run `mise run httpyac:patch` on Renovate's branch and adapt the patch, or drop it once upstream has fixed
  the bug.
- **Major httpyac versions**, which Renovate doesn't merge on its own.
- **The extension's releases**, prepared and merged by hand.
- **The Zed registry**, which needs a PR for each extension release ([#7](https://gitlab.com/corthx/zed-ext-http/-/issues/7)).

## The first releases

<!-- Bootstrap only, to remove in https://gitlab.com/corthx/zed-ext-http/-/issues/12 -->

- httpyac is released by the first default-branch pipeline. Copy its `SHA256SUMS` into `runner/httpyac.sha256`.
- Until then the runner waits. Later, pinning an unreleased httpyac fails the pipeline.
- The extension starts at the `0.0.0` placeholder, which is never released.
