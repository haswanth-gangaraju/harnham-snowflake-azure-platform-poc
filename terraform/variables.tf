variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod"
  }
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "uksouth"
}

variable "suffix" {
  description = "Short random suffix for globally unique resource names"
  type        = string
  default     = "x7k"
}

variable "tenant_id" {
  description = "Azure AD tenant ID"
  type        = string
  sensitive   = true
}

variable "snowflake_account" {
  description = "Snowflake account identifier (org-account)"
  type        = string
}

variable "snowflake_warehouse_size" {
  description = "Snowflake warehouse size"
  type        = string
  default     = "X-SMALL"
  validation {
    condition     = contains(["X-SMALL", "SMALL", "MEDIUM", "LARGE"], var.snowflake_warehouse_size)
    error_message = "warehouse_size must be X-SMALL, SMALL, MEDIUM, or LARGE"
  }
}
