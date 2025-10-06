#https://learn.microsoft.com/en-us/azure/aks/outbound-rules-control-egress
#Refer Azure Global required network rules

resource "azurerm_firewall_network_rule_collection" "networkrule" {
  name                = "NetRules-${var.env}"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = var.priority
  action              = "Allow"

  # Allow all network traffic rule
  rule {
    name = "allow-all-network-traffic"

    source_addresses = [
      "*"  # Allow from any source
    ]

    destination_ports = [
      "*"  # Allow all ports
    ]

    destination_addresses = [
      "*"  # Allow to any destination
    ]

    protocols = [
      "TCP",
      "UDP",
      "ICMP"
    ]
  }
}

resource "azurerm_firewall_application_rule_collection" "applicationrule" {
  name                = "AppRules-${var.env}"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = var.priority
  action              = "Allow"

  # Allow all HTTP traffic
  rule {
    name = "allow-all-http"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "80"
      type = "Http"
    }
  }

  # Allow all HTTPS traffic
  rule {
    name = "allow-all-https"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  # Allow all custom port traffic (if needed)
  rule {
    name = "allow-all-custom-ports"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "8080"
      type = "Http"
    }
  }

  rule {
    name = "allow-all-custom-https"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "8443"
      type = "Https"
    }
  }
}
