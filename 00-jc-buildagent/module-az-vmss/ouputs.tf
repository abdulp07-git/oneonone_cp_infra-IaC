resource "local_file" "private_key_pem" { 
    content = tls_private_key.rsa-key.private_key_pem 
    filename = "id_rsa_azure.pem" 
    file_permission = "0600" 
}