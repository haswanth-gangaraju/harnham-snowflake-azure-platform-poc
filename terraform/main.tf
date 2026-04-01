terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
    snowflake = {
      source  = "Snowflake-Labs/snowflake"
      version = "~> 0.87"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}

provider "snowflake" {
  account = var.snowflake_account
  # Authentication via managed identity / environment variables
}

# --- Resource Group ---
resource "azurerm_resource_group" "platform" {
  name     = "rg-data-platform-${var.environment}"
  location = var.location

  tags = {
    environment = var.environment
    project     = "data-platform"
    managed_by  = "terraform"
  }
}

# --- Azure Storage Module ---
module "azure_storage" {
  source = "./modules/azure_storage"

  resource_group_name = azurerm_resource_group.platform.name
  location            = var.location
  environment         = var.environment
  storage_account_name = "stplatform${var.environment}${var.suffix}"
  key_vault_name      = "kv-platform-${var.environment}-${var.suffix}"
  tenant_id           = var.tenant_id
}

# --- Snowflake Module ---
module "snowflake" {
  source = "./modules/snowflake"

  environment             = var.environment
  warehouse_size          = var.snowflake_warehouse_size
  storage_integration_arn = module.azure_storage.storage_integration_arn
  adls_stage_url          = "azure://${module.azure_storage.storage_account_name}.blob.core.windows.net/raw"

  depends_on = [module.azure_storage]
}
