# ==========================================
# Route Table Outputs
# ==========================================
# These outputs provide route table information for monitoring
# and reference by other modules

# ==========================================
# Route Table Resource ID
# ==========================================

output "id" {
  description = <<-EOT
    Azure resource ID of the route table.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/routeTables/{name}
    
    Used by:
    - Monitoring and diagnostics configurations
    - Azure Policy evaluations
    - Auditing and compliance reporting
    - Additional subnet associations (if needed)
    
    Route Table Information:
    - View routes: Azure Portal → Route Tables → Routes
    - Check associations: Azure Portal → Route Tables → Subnets
    - Monitor effectiveness: Network Watcher → Next Hop
    
    Verifying Route Table Function:
    
    1. Check Association:
       az network vnet subnet show \
         --resource-group <spoke-rg> \
         --vnet-name <spoke-vnet> \
         --name aks-subnet \
         --query routeTable.id
       
       Should return this route table ID
    
    2. View Routes:
       az network route-table route list \
         --resource-group <spoke-rg> \
         --route-table-name <route-table-name>
       
       Should show:
       - route-internal: 0.0.0.0/0 → Firewall private IP
       - route-internet: Firewall public IP/32 → Internet
    
    3. Test Routing (Network Watcher):
       - Source: AKS node or pod IP
       - Destination: External IP (e.g., 8.8.8.8)
       - Expected: Next hop = firewall private IP
       
       If next hop is "Internet", route table not working
    
    4. Verify Traffic Flow:
       # From AKS pod, check external IP
       kubectl run test --rm -it --image=busybox -- sh
       wget -qO- https://ifconfig.me
       
       Should return firewall public IP (SNAT)
       If returns different IP, traffic not going through firewall
    
    Route Table Effective Routes:
    View all effective routes for a NIC:
    az network nic show-effective-route-table \
      --resource-group <node-rg> \
      --name <aks-node-nic-name>
    
    Expected Output:
    - 0.0.0.0/0 → VirtualAppliance (firewall IP) [User route]
    - Firewall IP/32 → Internet [User route]
    - VNet CIDR → VnetLocal [System route]
    - Peered VNets → VNetPeering [System route]
    
    Troubleshooting Routing Issues:
    
    1. AKS Pods Cannot Reach Internet:
       - Verify route table associated: Check subnet configuration
       - Verify firewall IP correct: Check firewall output
       - Verify firewall rules allow traffic: Check firewall logs
       - Check NSG rules: Ensure not blocking outbound
    
    2. Traffic Not Going Through Firewall:
       - Check route table association
       - Verify no other route table on subnet
       - Check route propagation disabled if using BGP
       - Verify firewall is healthy and running
    
    3. Routing Loop:
       - Verify firewall exception route exists
       - Check firewall public IP/32 route present
       - Confirm next hop type is "Internet" for exception
    
    4. Performance Issues:
       - Check firewall throughput and scaling
       - Monitor firewall metrics (CPU, memory, connections)
       - Consider firewall SKU upgrade if needed
       - Check for SNAT port exhaustion
    
    Route Table Modification:
    - Changing routes applies immediately
    - May cause brief traffic interruption
    - Test changes in non-production first
    - Monitor firewall logs after changes
    
    Common Route Table Changes:
    1. Update firewall IP (after firewall redeployment)
    2. Add route for specific service (bypass firewall)
    3. Temporarily disable by removing association
    4. Add routes for on-premises (via VPN gateway)
    
    Best Practices:
    - Document all custom routes and their purpose
    - Test routing changes in dev/test first
    - Monitor firewall logs after changes
    - Use Network Watcher to verify routing
    - Create alerts for route table modifications
    - Maintain route table as code (this Terraform)
  EOT
  value = azurerm_route_table.route.id
}
