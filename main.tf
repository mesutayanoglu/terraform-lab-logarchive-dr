data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "primary_rg" {
    name = "rg-${var.workload}-${var.environment}-weu"
    location = var.primary_region
    tags = var.tags
}

resource "azurerm_resource_group" "secondary_rg" {
    name = "rg-${var.workload}-${var.environment}-neu"
    location = var.secondary_region
    tags = var.tags
}

# When purge protection is on, a vault or an object in the deleted state can't be purged until the retention period passes.
resource "azurerm_key_vault" "primary_kv" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    name = "kv-${var.workload}-${var.environment}-weu"
    location = azurerm_resource_group.primary_rg.location
    resource_group_name = azurerm_resource_group.primary_rg.name
    sku_name = "standard"
    soft_delete_retention_days = 7
    purge_protection_enabled = true
    tags = var.tags
}

resource "azurerm_key_vault" "secondary_kv" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    name = "kv-${var.workload}-${var.environment}-neu"
    location = azurerm_resource_group.secondary_rg.location
    resource_group_name = azurerm_resource_group.secondary_rg.name
    sku_name = "standard"
    soft_delete_retention_days = 7
    purge_protection_enabled = true
    tags = var.tags
}

# Permissions to manage keys in the key vault. I will assign these permissions to the user who is running terraform and to the managed identity of the storage account.
resource "azurerm_key_vault_access_policy" "primary_kv_access_policy_admin" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id
    key_vault_id = azurerm_key_vault.primary_kv.id
    key_permissions = [ "Create","Delete","Get","List","Purge","Recover","Update","GetRotationPolicy","SetRotationPolicy" ]
}

resource "azurerm_key_vault_access_policy" "secondary_kv_access_policy_admin" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id
    key_vault_id = azurerm_key_vault.secondary_kv.id
    key_permissions = [ "Create","Delete","Get","List","Purge","Recover","Update","GetRotationPolicy","SetRotationPolicy" ]
}

resource "azurerm_key_vault_key" "primary_kv_key" {
    name = "key-${var.workload}-${var.environment}-weu"
    key_vault_id = azurerm_key_vault.primary_kv.id
    key_type = "RSA"
    key_size = 2048
    key_opts = [ "decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey" ]
    tags = var.tags
    depends_on = [ azurerm_key_vault.primary_kv,azurerm_key_vault_access_policy.primary_kv_access_policy_admin ]
}

resource "azurerm_key_vault_key" "secondary_kv_key" {
    name = "key-${var.workload}-${var.environment}-neu"
    key_vault_id = azurerm_key_vault.secondary_kv.id
    key_type = "RSA"
    key_size = 2048
    key_opts = [ "decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey" ]
    tags = var.tags
    depends_on = [ azurerm_key_vault.secondary_kv,azurerm_key_vault_access_policy.secondary_kv_access_policy_admin ]
}

# I will create a managed identity and assign it to the storage account. Then I will give this identity permissions to access the key vault and use the key for encryption.
resource "azurerm_storage_account" "primary_st" {
    name = "st${var.workload}${var.environment}weu"
    resource_group_name = azurerm_resource_group.primary_rg.name
    location = azurerm_resource_group.primary_rg.location
    account_tier = "Standard"
    account_replication_type = "LRS"
    account_kind = "StorageV2"
    identity {
      type = "SystemAssigned"
    }
    blob_properties {
      versioning_enabled = true
      change_feed_enabled = true
    }
    tags = var.tags
}

resource "azurerm_storage_account" "secondary_st" {
    name = "st${var.workload}${var.environment}neu"
    resource_group_name = azurerm_resource_group.secondary_rg.name
    location = azurerm_resource_group.secondary_rg.location
    account_tier = "Standard"
    account_replication_type = "LRS"
    account_kind = "StorageV2"
    identity {
      type = "SystemAssigned"
    }
    blob_properties {
      versioning_enabled = true
      change_feed_enabled = true
    }
    tags = var.tags
}

resource "azurerm_key_vault_access_policy" "primary_kv_access_policy_mi" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = azurerm_storage_account.primary_st.identity[0].principal_id
    key_vault_id = azurerm_key_vault.primary_kv.id
    key_permissions = [ "Get","WrapKey","UnwrapKey" ]
}

resource "azurerm_key_vault_access_policy" "secondary_kv_access_policy_mi" {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = azurerm_storage_account.secondary_st.identity[0].principal_id
    key_vault_id = azurerm_key_vault.secondary_kv.id
    key_permissions = [ "Get","WrapKey","UnwrapKey" ]
}

# I will define a CMK for the storage account and specify the key vault and the key to use for encryption.
resource "azurerm_storage_account_customer_managed_key" "cmk_primary_key" {
    storage_account_id = azurerm_storage_account.primary_st.id
    key_vault_key_id   = azurerm_key_vault_key.primary_kv_key.id
    depends_on         = [ azurerm_key_vault_access_policy.primary_kv_access_policy_mi ]
}

resource "azurerm_storage_account_customer_managed_key" "cmk_secondary_key" {
    storage_account_id = azurerm_storage_account.secondary_st.id
    key_vault_key_id   = azurerm_key_vault_key.secondary_kv_key.id
    depends_on         = [ azurerm_key_vault_access_policy.secondary_kv_access_policy_mi ]
}

resource "azurerm_storage_container" "primary_st_container" {
    name                  = "container-${var.workload}-${var.environment}-weu"
    storage_account_id    = azurerm_storage_account.primary_st.id
    container_access_type = "private"
}

resource "azurerm_storage_container" "secondary_st_container" {
    name                  = "container-${var.workload}-${var.environment}-neu"
    storage_account_id    = azurerm_storage_account.secondary_st.id
    container_access_type = "private"
}

resource "azurerm_storage_object_replication" "st_obj_rep" {
    source_storage_account_id = azurerm_storage_account.primary_st.id
    destination_storage_account_id = azurerm_storage_account.secondary_st.id
    rules {
        source_container_name = azurerm_storage_container.primary_st_container.name
        destination_container_name = azurerm_storage_container.secondary_st_container.name
    }
}
