# Infrastructure

This project's GitLab configuration (labels, issue boards, pipeline schedules and the bots' service accounts) is
managed as code with [OpenTofu](https://opentofu.org/). Change it by editing HCL and merging a merge request, not in
the GitLab UI: a manual change is reverted by the next apply.

## Layout

`terraform/live/<unit>/` holds one small root module per concern. Each one calls a versioned module that the
`infrastructure` repository publishes to the GitLab module registry (`gitlab.com/corthx/<module>/gitlab`).

The units fall into three kinds:

- **Project settings**, such as the labels (including `tofu:plan` / `tofu:apply`), the issue boards, the protected
  tags and the project's own settings.
- **Bots**: service accounts whose tokens each unit stores as a CI/CD variable for the jobs that need them. The
  terraform provider bot authenticates the GitLab provider in every unit, and a separate rotator bot rotates the
  provider bot's own token. Every other bot serves a single job, such as posting plans on merge requests, running
  Renovate or triaging community contributions.
- **Pipeline schedules**, one per `SCHEDULE_TASK`, such as the weekly token rotation that re-applies the bot units.

GitLab manages the state: each unit has its own encrypted state, named after the unit. `backend "http" {}` stays empty
in code, and the OpenTofu CI component fills it in. No state file or `.terraform` directory is ever committed; the
`.terraform.lock.hcl` files are.

## Day-to-day

- **Merge requests**: a unit's `plan` job runs when the merge request changes that unit's files. Add the `tofu:plan`
  label to plan every unit, or `tofu:apply` to plan every unit and expose a manual `apply` on the merge request.
- **Default branch**: after a merge, the changed units plan again and their `apply` job waits for a manual run.
- **Manual runs**: a pipeline run from the UI on the default branch plans every unit and exposes every `apply`.
- **Token rotation**: the weekly schedule re-applies the bot units, which rotates any token within 14 days of
  expiring.

Locally, `mise run tofu:format`, `mise run tofu:lint` and `mise run tofu:lock:all` format, lint and validate the units,
and refresh their provider lock files. When `.tf` files are staged, the prek hooks format them, autofix their lint
errors, then validate the units.

## Dependency updates (Renovate)

GitLab has no hosted Renovate app, so Renovate runs from this project's pipeline: the `renovate` job
(`.gitlab/ci/renovate.gitlab-ci.yml`) runs on the daily `SCHEDULE_TASK=renovate` schedule as the renovate bot, and
opens update merge requests from `renovate/*` branches, labeled `dependencies`. The update policy lives in
`renovate.json5`, validated by the `lint:renovate-config` job when it changes.

Renovate keeps the provider, the `corthx/*` modules, OpenTofu and the OpenTofu CI component up to date. OpenTofu and
the component are written twice (`mise.toml` and the component's `opentofu_version` input, the include ref and its
`version` input): each copy carries a `# renovate:` comment, and one merge request labeled `tofu:plan` bumps both.

## Community contributions (gitlab-triage)

The `triage` job runs [gitlab-triage](https://gitlab.com/gitlab-org/ruby/gems/gitlab-triage) on the hourly
`SCHEDULE_TASK=triage` schedule as the triage bot. It labels open issues and merge requests from non-members
`community contribution` and pings the maintainer in a comment. The label also prevents a second ping, so don't remove
it. The rules live in `.triage-policies.yml`; add `--dry-run` to the command to try a change without writing anything.

The rules' `slack` action (`.gitlab/triage/slack.rb`) posts to Slack when the `TRIAGE_SLACK_WEBHOOK_URL` CI/CD
variable holds an incoming webhook URL. Set it by hand in the GitLab UI: masked, hidden, protected and scoped to the
`triage` environment.

## Destroying the infrastructure

Run a pipeline on the default branch with the `destroy_infra` input set to `true`. This exposes a manual `destroy`
job per unit, except `project-settings`, whose destroy would delete the project. Destroying `labels` and `issue-boards`
deletes the project's labels and boards.
