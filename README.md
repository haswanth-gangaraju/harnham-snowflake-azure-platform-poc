# Snowflake on Azure Platform Build — Investment & Asset Management POC

A production-grade demonstration of greenfield cloud data platform engineering for investment and asset management. Implements Terraform IaC for complete Azure provisioning (ADLS Gen2, Key Vault, managed identity) + Snowflake platform configuration (RBAC, external stage, network policies) + Python data pipeline layer with validation gates + Azure DevOps CI/CD.

## Architecture

```
┌──────────────────────────────────────────────────────────┐
│               TERRAFORM IaC LAYER                        │
│  Azure: ADLS Gen2 | Key Vault | Managed Identity        │
│  Snowflake: Warehouse | Databases | RBAC | Ext Stage    │
└────────────────────────┬─────────────────────────────────┘
                         │  (Azure DevOps CI/CD: plan → apply)
                         ▼
┌──────────────────────────────────────────────────────────┐
│               DATA PLATFORM LAYER                        │
│  Snowflake (on Azure) — RBAC-controlled data warehouse   │
│    ├── RAW schema (external stage → landing tables)      │
│    ├── ANALYTICS schema (validated, transformed tables)  │
│    └── REPORTING schema (finance & planning views)       │
└────────────────────────┬─────────────────────────────────┘
                         │
                         ▼
┌──────────────────────────────────────────────────────────┐
│           PYTHON PIPELINE LAYER                          │
│  Validation gates | Quality assurance | Monitoring       │
└──────────────────────────────────────────────────────────┘
```

## Tech Stack

| Component | Technology |
|---|---|
| Cloud | Azure (ADLS Gen2, Key Vault, Managed Identity) |
| Data Warehouse | Snowflake (external stage, RBAC, network policies) |
| IaC | Terraform (Azure provider + Snowflake provider) |
| CI/CD | Azure DevOps YAML pipeline |
| Pipelines | Python (validation, quality assurance) |
| Testing | pytest (22 tests) |

## Project Structure

```
harnham-snowflake-azure-platform-poc/
├── terraform/
│   ├── main.tf                    # Root Terraform config
│   ├── variables.tf               # Input variables
│   ├── outputs.tf                 # Platform outputs
│   ├── backend.tf                 # Azure Blob state backend
│   └── modules/
│       ├── azure_storage/         # ADLS Gen2 + Key Vault + managed identity
│       │   ├── main.tf
│       │   └── variables.tf
│       └── snowflake/             # Snowflake warehouse, DB, RBAC, ext stage
│           ├── main.tf
│           └── variables.tf
├── pipeline/
│   ├── validator.py               # Data validation and quality gates
│   └── platform_health.py        # Platform health checks and monitoring
├── tests/
│   ├── test_validator.py
│   └── test_platform_health.py
├── azure-pipelines.yml            # CI/CD: Terraform + test pipeline
├── requirements.txt
└── README.md
```

## Terraform IaC — Key Modules

### Azure Storage Module
- ADLS Gen2 storage account with hierarchical namespace
- Containers: `raw/`, `processed/`, `archive/`
- Key Vault for Snowflake credentials and pipeline secrets
- User-assigned managed identity for pipeline authentication

### Snowflake Module
- Snowflake warehouse (auto-suspend, auto-resume)
- Databases: RAW, ANALYTICS, REPORTING
- RBAC role hierarchy: PLATFORM_ADMIN → PLATFORM_ENGINEER → PLATFORM_ANALYST → PLATFORM_READER
- External stage pointing to ADLS Gen2 (SAS token from Key Vault)
- Network policy restricting to Azure egress IPs

## Running the POC

```bash
# Infrastructure
cd terraform/
terraform init -backend-config="environment=dev"
terraform workspace select dev
terraform plan -out=tfplan
terraform apply tfplan

# Tests
pip install -r requirements.txt
pytest tests/ -v

# Platform health check
python -m pipeline.platform_health --environment dev
```
