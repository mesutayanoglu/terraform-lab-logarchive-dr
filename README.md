# Azure Log Archive & DR Lab

## Overview?
This project creates a cross-region log archiving solution on Azure using Terraform.
Files uploaded to the primary storage account are automatically copied to a secondary 
storage account in a different region. Both storage accounts use Customer-Managed Keys 
for encryption.

## Architecture
- 2 Resource Groups (West Europe + North Europe)
- 2 Key Vaults with Customer-Managed Keys (one per region)
- 2 Storage Accounts with Managed Identity
- Object Replication rule (primary → secondary, automatic)
- Blob versioning and change feed enabled

## Prerequisites
- Azure subscription
- Terraform >= 1.0
- Azure CLI

## How to deploy
```bash
az login
terraform init
terraform plan
terraform apply
```

## How to test
1. Upload a file to the primary container
2. Wait a few minutes
3. Check the secondary container, the file should be there

## Cleanup
```bash
terraform destroy
```