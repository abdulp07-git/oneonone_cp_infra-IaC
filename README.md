# **Azure Hub-Spoke Infrastructure**

## **Overview**

This Terraform infrastructure implements a hub-and-spoke network architecture on Microsoft Azure, designed for scalable, secure, and centralized management of multi-environment applications. The architecture supports development and UAT environments with centralized security, monitoring, and connectivity services.

## **Diagram**



## 

## **Naming Convention**

The infrastructure follows a consistent naming pattern:

* **Hub Resources**: `jc-default-hub-<resourceName>`  
* **Spoke Resources**: `jc-<environment>-spoke-<resourceName>`  
* **Common Resources**: `jc-infra-common-<resourceName>`

Examples:

* Hub resource group: `jc-default-hub-rg`  
* Dev spoke resource group: `jc-dev-spoke-rg`  
* UAT spoke resource group: `jc-uat-spoke-rg`

## **Directory Structure**

oneonone\_cp\_infra-IaC/  
├── api-policies/                     \# APIM policy definitions  
├── custom-dns/                     \# configMap for Keyclock  
├── ingress-controller/            \# Kubernetes ingress YAML files  
├── module-az-\*/                    \# Terraform modules for Azure resources  
├── root-hub/                          \# Hub network Terraform configuration  
└── root-spoke/                      \# Spoke network Terraform configuration

## **Infrastructure Components**

### **Hub Network (`jc-default-hub-rg`)**

The hub serves as the central point for shared services and security controls:

#### **Core Services**

* **Application Gateway \+ WAF**: Entry point with Web Application Firewall protection  
* **API Management (APIM)**: API routing, validation, and management  
* **Azure Firewall**: Centralized outbound traffic control via User Defined Routes  
* **Bastion Host \+ VM**: Secure administrative access to infrastructure  
* **Site-to-Site VPN**: Connectivity to on-premises networks  
  


#### **Monitoring & Observability**

* **Azure Monitor**: Managed Prometheus workspace for metrics collection  
* **Azure Managed Grafana**: Visualization and dashboards  
* **Log Analytics**: Centralized logging workspace  
* **Jaeger:** Centralized Jaeger instance to collect matrics from all spoke AKS

#### **Connectivity**

* **Azure Front Door**: Global CDN with private endpoint connectivity to storage accounts  
* **Private DNS Zones**: Centralized DNS resolution for private endpoints

### **Spoke Networks (Per Environment)**

Each spoke represents an isolated environment (dev, uat) with dedicated resources:

#### **Compute & Applications**

* **Azure Kubernetes Service (AKS)**: Containerized application platform  
* **RabbitMQ \+ Redis VM**: Message queuing and caching services  
* **MongoDB VM**: Document database services

#### **Data Services**

* **PostgreSQL Flexible Server**: Managed database with private endpoint  
* **Storage Account**: Static asset storage with private access only

#### **Networking**

* **User Defined Routes**: Forces AKS outbound traffic through hub firewall  
* **Virtual Network Peering**: Connectivity to hub and common networks

### **Common Infrastructure (`jc-infra-common-rg`)**

Shared resources across all environments:

* **Azure Key Vault**: Infrastructure secrets, certificates, and credentials  
* **Storage Account**: Terraform state file storage  
* **HashiCorp Vault VM**: Application environment variables and secrets  
* **SonarQube VM**: Code quality and security scanning  
* **VM Template**: Base image for all infrastructure VMs

## 

## **Traffic Flow**

### **Inbound Traffic Path**

Internet Users → Application Gateway \+ WAF → APIM → Nginx Ingress Controller → AKS Pods → Microservices

#### **APIM Routing Logic**

APIM routes requests based on subdomain patterns:

* `api-admin-dev.enftbazudev.jaspercolin.com` → Dev AKS cluster  
* `api-admin-uat.enftbazudev.jaspercolin.com` → UAT AKS cluster

### **Outbound Traffic Path**

AKS Pods → User Defined Routes → Azure Firewall (Hub) → Internet

### **Static Asset Access**

Users → Azure Front Door → Private Endpoint → Storage Account (Spoke)

## **Network Connectivity**

### **Peering Relationships**

1. **Hub-Spoke Peering**: Connects each spoke to the central hub

   * Hub to Spoke: Gateway transit enabled  
   * Spoke to Hub: Use remote gateways enabled  
2. **Spoke-Common Peering**: Connects spokes to common infrastructure

   * Allows access to HashiCorp Vault and SonarQube  
3. **Spoke-VMSS Peering**: Connects spokes to build agent infrastructure

   * Enables CI/CD pipeline access to AKS clusters

### **DNS Resolution**

* **Private DNS Zones**: Created in hub for centralized management  
* **DNS Links**: Established between zones and all relevant VNets  
* **AKS Private DNS**: Automatically linked to hub and VMSS networks

## **Monitoring Architecture**

### **Metrics Collection**

AKS Infrastructure → Prometheus (Managed) → Grafana (Visualization)

### **Observability Pipeline**

AKS Services → OTEL Collector → Jaeger (Bastion VM) → Grafana (Datasource)

#### **Components**

* **OTEL Collector**: Deployed in AKS to collect logs and traces  
* **Jaeger**: Installed on Bastion VM for distributed tracing  
* **Grafana**: Configured with Jaeger as datasource for trace visualization  
* **Prometheus**: Collects infrastructure metrics (CPU, memory, pod metrics)

## **Security Features**

### **Web Application Firewall (WAF)**

* **OWASP Rule Set**: Protection against common web vulnerabilities  
* **Custom Rules**: Tailored security policies  
* **Geo-blocking**: Country-based traffic filtering  
* **Rate Limiting**: Request throttling protection

### **Network Security**

* **Private Endpoints**: All data services accessed privately  
* **Network Security Groups**: Subnet-level traffic control  
* **Azure Firewall**: Application and network rule enforcement  
* **Private DNS**: Internal name resolution only

### **Identity & Access Management**

* **Managed Identities**: Used for all service-to-service authentication  
* **RBAC Assignments**: Least privilege access control  
* **Key Vault Integration**: Secure secrets and certificate management

## **Deployment**

### **Prerequisites**

* Azure subscription with appropriate permissions  
* Azure DevOps project with service connections  
* Terraform backend storage account configured

### **Pipeline Execution**

**Hub Deployment**:

 \# Creates hub infrastructure first  
\# Exports configuration to JSON file

1. 

**Spoke Deployment**:

 \# Reads hub configuration from JSON  
\# Creates spoke infrastructure per environment

2. 

**Post-Deployment**:

 \# Apply Kubernetes ingress controller configurations  
\# Configure monitoring and observability components

3. 

### **Pipeline Files**

* `.azurepipeline.yml`: Main deployment pipeline  
* Destruction pipeline available for complete infrastructure teardown

## **Module Structure**

### **Compute & Container Modules**

* `module-az-aks`: Azure Kubernetes Service with monitoring integration and specialized node pools  
* `module-az-virtual-machine`: Linux virtual machines with auto-generated SSH keys  
* `module-az-acr`: Azure Container Registry for Docker images

### **API & Application Gateway Modules**

* `module-az-apim`: API Management with custom domain and certificate support  
* `module-az-api`: Individual API configuration within APIM  
* `module-az-api-operation`: API operation definitions (GET, POST, PUT, DELETE, etc.)  
* `module-az-api-operation-policy`: XML policy assignment for API operations  
* `module-az-application-gateway`: Application Gateway with WAF integration

### **Networking Modules**

* `module-az-virtual-network`: VNet creation and CIDR configuration  
* `module-az-subnet`: Subnet creation with delegation and service endpoints  
* `module-az-peering`: VNet peering relationships with gateway transit options  
* `module-az-network-firewall`: Azure Firewall with application and network rules  
* `module-firewall-rule`: Firewall rule collections for network and application traffic  
* `module-az-route-table`: User Defined Routes with subnet associations  
* `module-az-public-ip`: Static public IP addresses with zone redundancy

### **DNS & Name Resolution Modules**

* `module-az-dns-zone`: Private DNS zone creation  
* `module-az-dns-zone-link`: DNS zone to VNet linking for name resolution

### **Database & Storage Modules**

* `module-az-postgres-db`: PostgreSQL Flexible Server with private DNS integration  
* `module-az-storage-account`: Storage accounts with private endpoints and CORS  
* `module-az-container`: Blob storage container creation

### **Security & Identity Modules**

* `module-az-waf`: Web Application Firewall policies with custom rules  
* `module-az-useridentity`: User-assigned managed identities  
* `module-az-role-assignment`: RBAC role assignments  
* `module-az-iam`: Identity and Access Management groups (ACR readers, AKS admins)

### **Monitoring & Observability Modules**

* `module-az-monitoring`: Prometheus, Grafana, and Log Analytics workspace  
* `module-az-bastion`: Azure Bastion for secure VM access

### **VPN & Connectivity Modules**

* `module-az-local-network-gwy`: Local network gateway for site-to-site VPN  
* `module-az-virtual-network-gwy`: Virtual network gateway configuration  
* `module-az-s2s`: Site-to-site VPN connection setup

### **CDN & Front Door Modules**

* `module-az-hub-frontdoor`: Azure Front Door profile and endpoint creation  
* `module-az-spoke-frontdoor`: Origin groups, origins, routing rules, and caching policies

### **Infrastructure Management Modules**

* `module-az-resource-group`: Resource group creation with tagging  
* `module-keyvault-cert`: Certificate retrieval from Azure Key Vault  
* `module-keyvault-data`: Secret and configuration data from Key Vault

## **Environment Configuration**

### **Dev Environment**

* **VNet CIDR**: `10.56.0.0/16`  
* **AKS Service CIDR**: `172.16.0.0/20`  
* **AKS Nodes**: 1-6 auto-scaling  
* **Database**: PostgreSQL GP\_Standard\_D4s\_v3

### **UAT Environment**

* **VNet CIDR**: `10.57.0.0/16`  
* **AKS Service CIDR**: `172.16.16.0/20`  
* **AKS Nodes**: 1-6 auto-scaling  
* **Database**: PostgreSQL GP\_Standard\_D4s\_v3

## **Post-Deployment Configuration**

1. Create and import databases into postgres  
2. Install SonarCube, MongoDB, Redis-cache, RabbitMQ and HashicorpVault on VM’s  
3. Update AKS private IP in APIM policies to route requests to respective environments.  
4. Deploy OTEL collector using YAML  
   

### **Monitoring Setup**

1. OTEL collector automatically deployed to AKS  
2. Jaeger configured on Bastion VM  
3. Grafana datasources configured for Prometheus and Jaeger

### **Application Deployment**

Applications deploy to AKS through CI/CD pipelines with:

* Image pull from shared ACR  
* Configuration from HashiCorp Vault  
* Ingress routing through Nginx

## **Disaster Recovery**

### **Backup Strategy**

* **Database**: Automated backups with 7-day retention  
* **Storage**: LRS replication within region  
* **Configuration**: Terraform state in versioned storage

### **High Availability**

* **Application Gateway**: Zone-redundant deployment  
* **AKS**: Multi-zone node pools  
* **Database**: Zone-redundant PostgreSQL

## **Cost Optimization**

### **Resource Sizing**

* **AKS**: Auto-scaling enabled (1-6 nodes)  
* **VMs**: Appropriately sized (Standard\_B2s for middleware)  
* **Storage**: Standard tier with lifecycle policies

### **Environment Management**

* Development environments can be shut down during off-hours  
* Separate resource groups enable granular cost tracking

## **Troubleshooting**

### **Common Issues**

1. **AKS Connectivity**: Check firewall rules and UDR configuration  
2. **Private Endpoint DNS**: Verify DNS zone links and resolution  
3. **Application Gateway Health**: Review backend pool health probes  
4. **APIM Routing**: Validate custom domain certificates and policies

### **Monitoring Access**

* **Grafana**: Access through Application Gateway with SSO  
* **Bastion**: Secure shell access to infrastructure VMs  
* **Logs**: Centralized in Log Analytics workspace

## **Contributing**

### **Making Changes**

1. Update appropriate Terraform modules  
2. Test changes in development environment  
3. Submit pull request for review  
4. Deploy through Azure DevOps pipeline

### **Module Development**

Follow the established module pattern with:

* Consistent variable naming  
* Comprehensive outputs  
* Appropriate resource tagging  
* README documentation

## **Support**

For infrastructure support:

* Check Azure DevOps pipeline logs for deployment issues  
* Review Grafana dashboards for performance metrics  
* Access Bastion VM for direct infrastructure troubleshooting  
* Consult Key Vault for current configuration values

