output "primary_st_name" {
    value = azurerm_storage_account.primary_st.name
}

output "secondary_st_name" {
  value = azurerm_storage_account.secondary_st.name
}

output "primary_st_blob_endpoint" {
  value = azurerm_storage_account.primary_st.primary_blob_endpoint
}

output "secondary_st_blob_endpoint" {
  value = azurerm_storage_account.secondary_st.primary_blob_endpoint
}

output "object_rep_policy_id" {
  value = azurerm_storage_object_replication.st_obj_rep.id
}