variable "environment" { type = string }
variable "warehouse_size" { type = string; default = "X-SMALL" }
variable "adls_stage_url" { type = string }
variable "storage_integration_arn" { type = string; default = "" }
variable "azure_tenant_id" { type = string; default = "" }
variable "allowed_ip_list" { type = list(string); default = [] }
