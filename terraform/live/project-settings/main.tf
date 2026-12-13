terraform {
  required_version = ">=1.9, <2.0.0"

  backend "http" {}

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.6"
    }
  }
}

locals {
  project = "corthx/zed-ext-http"
}

provider "gitlab" {
  base_url = "https://gitlab.com"
}

module "project_settings" {
  source  = "gitlab.com/corthx/project-settings/gitlab"
  version = "0.0.9"

  project            = local.project
  name               = "zed-ext-http"
  description        = "[Zed](https://zed.dev) extension for HTTP request files (`.http`). Brings syntax highlighting and editing support for HTTP requests to Zed, so you can write and keep API calls next to your code, in the same format as REST Client and the JetBrains HTTP Client."
  topics             = ["Zed", "http", "http-client", "rest-api", "rest-client", "zed-extension"]
  visibility_level   = "public"
  merge_access_level = "maintainer"
  mr_title_template  = "<type>: %%{issue_title} #%%{issue_id}"

  features = {
    forking          = "enabled"
    releases         = "enabled"
    package_registry = "public"
  }
}
