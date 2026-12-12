terraform {
  required_version = ">=1.9, <2.0.0"

  backend "http" {}

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.3"
    }
  }
}

locals {
  project = "corthx/zed-ext-http"
}

provider "gitlab" {
  base_url = "https://gitlab.com"
}

resource "gitlab_tag_protection" "all" {
  project             = local.project
  tag                 = "*"
  create_access_level = "maintainer"
}
