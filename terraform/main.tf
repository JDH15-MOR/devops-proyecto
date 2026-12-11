locals {
  clean_env = lower(replace(var.environment, "/[^a-zA-Z0-9]/", ""))
  common_tags = {
    environment = var.environment
    project     = "devops-academia"
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.environment}-devops"
  location = var.location
  tags     = local.common_tags
}

# resource "azurerm_virtual_network" "main" {
#   name                = "vnet-${var.environment}-devops"
#   resource_group_name = azurerm_resource_group.main.name
#   location            = azurerm_resource_group.main.location
#   address_space       = ["10.0.0.0/16"]
#   tags                = local.common_tags
# }

# resource "random_id" "storage_suffix" {
#   byte_length = 4
# }

# resource "azurerm_storage_account" "main" {
#   name                     = lower(substr("st${local.clean_env}devops${random_id.storage_suffix.hex}", 0, 24))
#   resource_group_name      = azurerm_resource_group.main.name
#   location                 = azurerm_resource_group.main.location
#   account_tier             = "Standard"
#   account_replication_type = "LRS"
#   tags                     = local.common_tags
# }

resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-${var.environment}-devops"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = substr("aks${local.clean_env}devops", 0, 54)

  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  role_based_access_control_enabled = true
  local_account_disabled            = false

  azure_active_directory_role_based_access_control {
    admin_group_object_ids = [
      "36900c7b-582c-4f2f-a87e-005666c89e17"
      ]
    managed                = true
    azure_rbac_enabled     = true
    tenant_id              = "2ee29a69-0b35-4951-bc32-832df84a76bf"
  }

  identity {
    type = "SystemAssigned"
  }

  default_node_pool {
    name       = "default"
    node_count = var.node_count
    vm_size    = var.vm_size

    upgrade_settings {
      max_surge = "10%"
    }
  }

  tags = local.common_tags
}

resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "azurerm_container_registry" "acr" {
  name                = substr("acrdevops${local.clean_env}${random_string.suffix.result}", 0, 50)
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.common_tags
}

# Vincular AKS con ACR (pull sin credenciales)
resource "azurerm_role_assignment" "aks_acr" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}