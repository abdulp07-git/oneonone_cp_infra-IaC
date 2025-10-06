output "principal_id" {
  value = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

resource "local_file" "private_key_pem" { 
    content         = tls_private_key.rsa-key.private_key_pem 
    filename        = "${var.temp_dir}/${var.name}.pem" 
    file_permission = "0600" 
    depends_on = [ tls_private_key.rsa-key ]
}

output "private_ip_address" {
  description = "Private IP address of the virtual machine"
  value       = azurerm_linux_virtual_machine.vm.private_ip_address
}