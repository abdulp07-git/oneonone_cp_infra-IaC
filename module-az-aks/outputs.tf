output "dnszonename" {
  value = local.dnszonenameout
}

output "noderg" {
  value = azurerm_kubernetes_cluster.k8s.node_resource_group
}

locals {
    privatefqdn    = azurerm_kubernetes_cluster.k8s.private_fqdn
    splitdots      = split(".", local.privatefqdn)
    removeprefix   = slice(local.splitdots, length(local.splitdots) - 5, length(local.splitdots))
    dnszonenameout = join(".", local.removeprefix)
}