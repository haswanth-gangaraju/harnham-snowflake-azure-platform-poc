variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "environment" { type = string }
variable "storage_account_name" { type = string }
variable "key_vault_name" { type = string }
variable "tenant_id" { type = string; sensitive = true }
