#https://learn.microsoft.com/en-us/azure/aks/outbound-rules-control-egress
#Refer Azure Global required network rules

resource "azurerm_firewall_network_rule_collection" "networkrule" {
  name                = "NetRules"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = 100
  action              = "Allow"


    rule {
    name = "konnectivity-agent-udp"

    source_addresses = var.source_subnet

    destination_ports = [
      "1194",
    ]

    destination_addresses = [
      "AzureCloud.${var.region}"
    ]

    protocols = [
      "UDP"
    ]
  }

  rule {
    name = "konnectivity-agent-tcp"

    source_addresses = var.source_subnet

    destination_ports = [
      "9000",
    ]

    destination_addresses = [
      "AzureCloud.${var.region}"
    ]

    protocols = [
      "TCP"
    ]
  }

   rule {
    name = "ntp"

    source_addresses = var.source_subnet

    destination_ports = [
      "123",
    ]

    destination_fqdns  = [
      "ntp.ubuntu.com"
    ]

    protocols = [
      "UDP"
    ]
  }
  # your rules starts here below
}


resource "azurerm_firewall_application_rule_collection" "applicationrule" {
  name                = "AppRules"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = 100
  action              = "Allow"

  rule {
    name = "konnectivity-agent"

    source_addresses = var.source_subnet

    target_fqdns = [
      "*.hcp.${var.region}.azmk8s.io",
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "mcr"

    source_addresses = var.source_subnet

    target_fqdns = [
      "mcr.microsoft.com",
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

    rule {
    name = "mcrstg"

    source_addresses = var.source_subnet

    target_fqdns = [
      "*.data.mcr.microsoft.com", 
      "mcr-0001.mcr-msedge.net"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "azapi"

    source_addresses = var.source_subnet

    target_fqdns = [
      "management.azure.com"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "entra"

    source_addresses = var.source_subnet

    target_fqdns = [
      "login.microsoftonline.com"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "azpackages"

    source_addresses = var.source_subnet

    target_fqdns = [
      "packages.microsoft.com"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "cnimirror"

    source_addresses = var.source_subnet

    target_fqdns = [
      "acs-mirror.azureedge.net"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "cnipackages"

    source_addresses = var.source_subnet

    target_fqdns = [
      "packages.aks.azure.com"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

# your rules starts here below
   rule {
    name = "sampleruledockerio"

    source_addresses = var.source_subnet

    target_fqdns = [
      "*.docker.io",
       "*.docker.com"
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }
}