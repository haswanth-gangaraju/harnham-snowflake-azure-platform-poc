# Snowflake Platform Module — Warehouse, Databases, RBAC, External Stage

# --- Virtual Warehouse ---
resource "snowflake_warehouse" "platform" {
  name           = "WH_PLATFORM_${upper(var.environment)}"
  warehouse_size = var.warehouse_size
  auto_suspend   = 60    # seconds before auto-suspend
  auto_resume    = true
  initially_suspended = true

  comment = "Platform warehouse for ${var.environment} — managed by Terraform"
}

# --- Databases ---
resource "snowflake_database" "raw" {
  name    = "RAW_${upper(var.environment)}"
  comment = "Raw landing zone — managed by Terraform"
}

resource "snowflake_database" "analytics" {
  name    = "ANALYTICS_${upper(var.environment)}"
  comment = "Validated analytics layer — managed by Terraform"
}

resource "snowflake_database" "reporting" {
  name    = "REPORTING_${upper(var.environment)}"
  comment = "Finance and planning reporting layer — managed by Terraform"
}

# --- Schemas ---
resource "snowflake_schema" "raw_landing" {
  database = snowflake_database.raw.name
  name     = "LANDING"
}

resource "snowflake_schema" "analytics_core" {
  database = snowflake_database.analytics.name
  name     = "CORE"
}

resource "snowflake_schema" "reporting_finance" {
  database = snowflake_database.reporting.name
  name     = "FINANCE"
}

# --- RBAC Roles ---
resource "snowflake_role" "platform_admin" {
  name    = "PLATFORM_ADMIN_${upper(var.environment)}"
  comment = "Full DDL/DML access — data platform admins"
}

resource "snowflake_role" "platform_engineer" {
  name    = "PLATFORM_ENGINEER_${upper(var.environment)}"
  comment = "DML on all schemas — data engineers"
}

resource "snowflake_role" "platform_analyst" {
  name    = "PLATFORM_ANALYST_${upper(var.environment)}"
  comment = "SELECT on analytics + reporting — data analysts"
}

resource "snowflake_role" "platform_reader" {
  name    = "PLATFORM_READER_${upper(var.environment)}"
  comment = "SELECT on reporting only — business stakeholders"
}

# Role hierarchy grants
resource "snowflake_role_grants" "engineer_to_admin" {
  role_name = snowflake_role.platform_engineer.name
  roles     = [snowflake_role.platform_admin.name]
}

resource "snowflake_role_grants" "analyst_to_engineer" {
  role_name = snowflake_role.platform_analyst.name
  roles     = [snowflake_role.platform_engineer.name]
}

resource "snowflake_role_grants" "reader_to_analyst" {
  role_name = snowflake_role.platform_reader.name
  roles     = [snowflake_role.platform_analyst.name]
}

# --- External Stage (ADLS Gen2) ---
resource "snowflake_stage" "adls_raw" {
  name        = "STAGE_ADLS_RAW_${upper(var.environment)}"
  database    = snowflake_database.raw.name
  schema      = snowflake_schema.raw_landing.name
  url         = var.adls_stage_url
  storage_integration = snowflake_storage_integration.azure.name
  comment     = "External stage pointing to Azure ADLS Gen2 raw container"
}

resource "snowflake_storage_integration" "azure" {
  name    = "AZURE_STORAGE_INT_${upper(var.environment)}"
  type    = "EXTERNAL_STAGE"
  enabled = true

  storage_provider         = "AZURE"
  azure_tenant_id          = var.azure_tenant_id
  storage_allowed_locations = ["${var.adls_stage_url}"]
}

# --- Network Policy (restrict to Azure egress IPs) ---
resource "snowflake_network_policy" "platform" {
  name            = "NET_POLICY_PLATFORM_${upper(var.environment)}"
  allowed_ip_list = var.allowed_ip_list
  comment         = "Restrict Snowflake access to Azure data platform egress IPs"
}
