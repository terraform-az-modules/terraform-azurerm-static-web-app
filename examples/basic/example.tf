##-----------------------------------------------------------------------------
## Provider
##-----------------------------------------------------------------------------
provider "azurerm" {
  features {}
}

##-----------------------------------------------------------------------------
## Static Web App (Free SKU, module defaults)
## Replace the resource group name with an existing one.
##-----------------------------------------------------------------------------
module "static-web-app" {
  source              = "../.."
  name                = "core"
  environment         = "dev"
  label_order         = ["name", "environment", "location"]
  resource_group_name = "rg-core-dev-centralus"
  location            = "centralus"
}
