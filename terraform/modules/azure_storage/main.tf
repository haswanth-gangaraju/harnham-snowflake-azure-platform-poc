# Azure Storage Module — ADLS Gen2 + Key Vault + Managed Identity

resource "azurerm_storage_account" "platform" {
  name                     = var.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  is_hns_enabled           = true  # Hierarchical Namespace — ADLS Gen2

  min_tls_version = "TLS1_2"
  https_traffic_only_enabled = true

  blob_properties {
    versioning_enabled = true
    delete_retention_policy { days = 30 }
  }

  tags = {
    environment = var.environment
    managed_by  = "terraform"
  }
}

# Containers
resource "azurerm_storage_container" "raw" {
  name                  = "raw"
  storage_account_name  = azurerm_storage_account.platform.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "processed" {
  name                  = "processed"
  storage_account_name  = azurerm_storage_account.platform.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "archive" {
  name                  = "archive"
  storage_account_name  = azurerm_storage_account.platform.name
  container_access_type = "private"
}

# Key Vault for secrets (Snowflake credentials, pipeline keys)
resource "azurerm_key_vault" "platform" {
  name                = var.key_vault_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = var.tenant_id
  sku_name            = "standard"

  soft_delete_retention_days = 7
  purge_protection_enabled   = false  # set to true in prod

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
    ip_rules       = []
  }

  tags = { environment = var.environment; managed_by = "terraform" }
}

# User-assigned managed identity for pipeline authentication
resource "azurerm_user_assigned_identity" "pipeline" {
  name                = "mi-data-pipeline-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = { environment = var.environment; managed_by = "terraform" }
}

# RBAC: managed identity gets Storage Blob Data Contributor on the storage account
resource "azurerm_role_assignment" "pipeline_storage" {
  scope                = azurerm_storage_account.platform.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.pipeline.principal_id
}

# RBAC: managed identity gets Key Vault Secrets User
resource "azurerm_role_assignment" "pipeline_keyvault" {
  scope                = azurerm_key_vault.platform.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.pipeline.principal_id
}

output "storage_account_name" {
  value = azurerm_storage_account.platform.name
}

output "storage_integration_arn" {
  value = ""  # Populated by Snowflake storage integration after apply
}

output "managed_identity_client_id" {
  value = azurerm_user_assigned_identity.pipeline.client_id
}
