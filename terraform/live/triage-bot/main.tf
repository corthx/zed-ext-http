terraform {
  required_version = ">=1.9, <2.0.0"

  backend "http" {}

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "19.7.0"
    }
  }
}

locals {
  gitlab_base_url = "https://gitlab.com"
}

provider "gitlab" {
  base_url = local.gitlab_base_url
}

module "bot" {
  source  = "gitlab.com/corthx/service-account/gitlab"
  version = "0.0.13"

  gitlab_base_url = local.gitlab_base_url
  project         = "corthx/zed-ext-http"
  name            = "Triage Bot"
  username        = "zed-ext-http-triage-bot"
  # Labeling merge requests requires Developer.
  access_level = "developer"
  token_name   = "Triage Bot Token used in Zed HTTP Extension GitLab CI"
  token_scopes = ["api"]

  token_rotate_before_days       = 14
  token_rotation_expiration_days = 180

  # Protected: only the triage schedule, which runs on the default branch, needs it
  ci_variable_token_name              = "TRIAGE_TOKEN"
  ci_variable_token_environment_scope = "triage"
  ci_variable_token_protected         = true
  ci_variable_token_hidden            = true
  ci_variable_token_description       = "Token used by gitlab-triage to label and comment on community issues and MRs"

  avatar_path = "${path.module}/avatar.png"
}
