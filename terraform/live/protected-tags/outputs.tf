output "protected_tag" {
  value       = gitlab_tag_protection.all.tag
  description = "Pattern of the tags only maintainers can create"
}
