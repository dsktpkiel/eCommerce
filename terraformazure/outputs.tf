output "frontend_app_url" {
  value = "https://${azurerm_linux_web_app.frontend.default_hostname}"
}

output "backend_app_url" {
  value = "https://${azurerm_linux_web_app.backend.default_hostname}"
}

output "acr_login_server" {
  value = data.azurerm_container_registry.acr.login_server
}

output "backend_outbound_ip_addresses" {
  description = "Allow these addresses in the MongoDB network access list."
  value       = azurerm_linux_web_app.backend.possible_outbound_ip_addresses
}
