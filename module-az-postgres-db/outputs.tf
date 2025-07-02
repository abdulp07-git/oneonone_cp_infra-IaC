output "postgres-pvt-dns" {
  value = azurerm_private_dns_zone.postgres-pvt-dns.name
}