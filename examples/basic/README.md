<!-- BEGIN_TF_DOCS -->

# Azure Static Web App Module: basic example

The smallest call of the `terraform-azurerm-static-web-app` module: a Free SKU Static Web App in an existing resource group, with every optional input at its default (public network access off, system-assigned identity, no private endpoint, no diagnostic settings).

Replace `resource_group_name` with an existing resource group before planning.

---

## ✅ Requirements

| Name      | Version    |
|------------|------------|
| Terraform | >= 1.10.0  |
| Azurerm   | >= 4.31.0  |

---

## 📦 Modules

| Name           | Source | Version |
|----------------|--------|---------|
| static-web-app | ../../ | n/a     |

---

## 📤 Outputs

| Name | Description |
|------|-------------|
| `static_web_app_default_host_name` | Default host name associated with the Static Web App. |
| `static_web_app_id` | ID of the Static Web App. |
| `static_web_app_name` | Name of the Static Web App. |

<!-- END_TF_DOCS -->
