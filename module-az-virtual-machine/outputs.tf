output "principal_id" {
  value = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

resource "local_file" "private_key_pem" { 
    content         = tls_private_key.rsa-key.private_key_pem 
    filename        = "${path.cwd}/id_rsa_azure.pem" 
    file_permission = "0600" 
}