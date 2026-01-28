# Building VM Images with Packer, Ansible, and Azure Pipelines

## Table of Contents
1. [Overview](#overview)
2. [Understanding Packer](#understanding-packer)
3. [Understanding Ansible](#understanding-ansible)
4. [Packer vs Ansible](#packer-vs-ansible)
5. [Azure Pipeline Configuration](#azure-pipeline-configuration)
6. [Packer Configuration](#packer-configuration)
7. [Ansible Playbook Example](#ansible-playbook-example)
8. [Authentication in Packer + Ansible](#authentication-in-packer--ansible)
9. [Complete Workflow](#complete-workflow)

---

## Overview

This guide explains how to build custom VM images using Packer and Ansible within Azure Pipelines. The approach creates "golden images" with pre-installed software that can be deployed repeatedly, ensuring consistency across your infrastructure.

**Key Tools:**
- **Packer**: Creates VM images with pre-installed software
- **Ansible**: Configures and provisions software on VMs
- **Terraform**: Deploys infrastructure using the created images
- **Azure Pipelines**: Orchestrates the entire build and deployment process

---

## Understanding Packer

### What is Packer?

Packer is a tool by HashiCorp that automates the creation of machine images. It creates pre-configured VM images with applications, configurations, and dependencies already installed.

**Think of it as:** Creating a "golden image" or template that serves as a blueprint for new VMs.

### Key Features

- Creates images for multiple platforms (Azure, AWS, GCP, Docker, etc.)
- Automates the image building process
- Ensures consistency across environments
- Integrates with provisioners like Ansible, Shell scripts, Chef, Puppet

### Packer Commands

#### `packer init`

```bash
packer init buildagent.pkr.hcl
```

**What it does:**
1. Reads the Packer configuration file (`.pkr.hcl`)
2. Downloads required plugins (e.g., Azure plugin)
3. Installs plugin dependencies
4. Validates plugin versions

**Similar to:** `terraform init` or `npm install`

#### `packer build`

```bash
packer build -var "client_id=${CLIENT_ID}" \
             -var "client_secret=${CLIENT_SECRET}" \
             buildagent.pkr.hcl
```

**What it does:**
1. Creates a temporary VM based on specifications
2. Runs provisioners (installs software)
3. Captures the VM as an image
4. Deletes the temporary VM
5. Saves the reusable image

### Is Packer Pre-installed?

**No**, Packer is NOT installed by default on Microsoft-hosted Azure Pipeline agents (including `ubuntu-latest`).

**You need to install it manually:**

```yaml
- script: |
    curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
    sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
    sudo apt-get update && sudo apt-get install packer
  displayName: 'Install Packer'
```

**Exception:** If you're using a self-hosted agent with Packer pre-installed.

---

## Understanding Ansible

### What is Ansible?

Ansible is a configuration management and automation tool that configures running VMs and servers. It ensures systems are in the desired state through declarative playbooks.

### Key Features

- Agentless (uses SSH)
- Uses YAML playbooks for configuration
- Idempotent (can run multiple times safely)
- Can manage running infrastructure
- Works well with Packer as a provisioner

---

## Packer vs Ansible

| Aspect | Packer | Ansible |
|--------|--------|---------|
| **Purpose** | Creates VM images | Configures running VMs |
| **Target** | Temporary VMs during image build | Existing/deployed infrastructure |
| **Focus** | Image creation (immutable infrastructure) | Configuration management & maintenance |
| **Frequency** | Runs once to create image | Can run repeatedly for updates |
| **Output** | Reusable VM image | Configured running systems |
| **Example Use** | "Build a golden image with Docker installed" | "Install nginx on 10 running web servers" |

### How They Work Together

Packer can use Ansible as a provisioner:

```hcl
build {
  sources = ["source.azure-arm.buildagent"]
  
  provisioner "ansible" {
    playbook_file = "./playbook.yml"
  }
}
```

**Workflow:**
1. **Packer** creates the VM image
2. **Ansible playbooks** define what gets installed during image creation
3. Deploy VMs from that image
4. **Ansible** can update/configure those running VMs later

---

## Azure Pipeline Configuration

### Complete Pipeline Structure

```yaml
trigger:
  - main

variables:
  - group: jc-devops-vars

pool:
  vmImage: 'ubuntu-latest'

stages:
- stage: packer_init
  displayName: 'Build Image'
  jobs:
  - job: packer_init
    displayName: 'Packer Build Image'
    steps:
    - checkout: self
      persistCredentials: true
    
    # MISSING: Install Packer step
    - script: |
        curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
        sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
        sudo apt-get update && sudo apt-get install packer
      displayName: 'Install Packer'
    
    - script: |
        packer init buildagent.pkr.hcl
      displayName: 'Packer init'
      workingDirectory: '00-jc-buildagent/packer'
    
    - script: |
        packer build -var "client_id=${CLIENT_ID}" \
                     -var "client_secret=${CLIENT_SECRET}" \
                     -var "subscription_id=${SUBSCRIPTION_ID}" \
                     -var "tenant_id=${TENANT_ID}" \
                     -var "rg=${RG}" \
                     -var "imgname=${IMGNAME}" \
                     -var "vm_size=${VM_SIZE}" buildagent.pkr.hcl
      displayName: 'Build Image'
      workingDirectory: '00-jc-buildagent/packer'
      env: 
        CLIENT_ID: $(jc-devops-admin-sp-app-id)
        CLIENT_SECRET: $(jc-devops-admin-sp-secret)
        SUBSCRIPTION_ID: $(subscription-id)
        TENANT_ID: $(tenant-id)
        VM_SIZE: "Standard_D2as_v5"  #2vCPU and 8GB RAM
        RG: "jc-infra-common-rg"
        IMGNAME: 'jc-common-vm-image-$(Build.BuildNumber)'

- stage: terraform_plan
  displayName: 'Plan Buildagent'
  jobs:
  - job: tf_plan
    displayName: 'TF Plan'
    steps:
    - checkout: self
      persistCredentials: true
    - task: TerraformInstaller@0
      displayName: 'Install TF Source'
      inputs:
        terraformVersion: 'latest'
    - task: TerraformTask@5
      displayName: Init TF Source
      inputs:
        provider: 'azurerm'
        command: 'init'
        backendServiceArm: 'jc-devops-admin-sp'
        backendAzureRmStorageAccountName: 'jcinfrastorage'
        backendAzureRmContainerName: 'jcstatefiles'
        backendAzureRmKey: 'buildagent.tfstate'
        workingDirectory: '00-jc-buildagent'
    - task: TerraformTask@5
      displayName: Create TF Plan
      inputs:
        provider: 'azurerm'
        command: 'plan'
        commandOptions: '-var "image=jc-common-vm-image-$(Build.BuildNumber)" -out buildagent-tfplan -parallelism=25'
        environmentServiceNameAzureRM: 'jc-devops-admin-sp'
        workingDirectory: '00-jc-buildagent'
    - task: PublishBuildArtifacts@1
      enabled: true
      displayName: 'Publish TF Plan'
      inputs:
        PathtoPublish: '$(System.DefaultWorkingDirectory)/00-jc-buildagent/buildagent-tfplan'
        ArtifactName: 'buildagent-tfplan'

- stage: deploy_tf
  dependsOn:
    - terraform_plan
  displayName: 'Deploy Buildagent'
  jobs:
  - deployment: tf_deploy
    displayName: 'TF Deploy'
    environment: 'jc-infra-deploy'
    strategy:
      runOnce:
        deploy:
          steps:
            - checkout: self
              persistCredentials: true
            - task: TerraformInstaller@0
              displayName: 'Install TF Source'
              inputs:
                terraformVersion: 'latest'
            - task: TerraformTask@5
              displayName: Init TF Source
              inputs:
                provider: 'azurerm'
                command: 'init'
                backendServiceArm: 'jc-devops-admin-sp'
                backendAzureRmStorageAccountName: 'jcinfrastorage'
                backendAzureRmContainerName: 'jcstatefiles'
                backendAzureRmKey: 'buildagent.tfstate'
                workingDirectory: '00-jc-buildagent'
            - task: DownloadPipelineArtifact@2
              displayName: 'Download TF Plan'
              inputs:
                artifactName: 'buildagent-tfplan'
                path: '$(System.DefaultWorkingDirectory)/00-jc-buildagent'
            - task: TerraformTask@5
              displayName: Run TF Apply
              inputs:
                provider: 'azurerm'
                command: 'apply'
                commandOptions: 'buildagent-tfplan' 
                environmentServiceNameAzureRM: 'jc-devops-admin-sp'
                workingDirectory: '00-jc-buildagent'
```

### Pipeline Stages Explained

#### Stage 1: Build Image with Packer
- Installs Packer
- Initializes Packer configuration
- Builds VM image with specified software
- Creates image named `jc-common-vm-image-<BuildNumber>`

#### Stage 2: Terraform Plan
- Plans infrastructure deployment
- Uses the image created in Stage 1
- Creates execution plan
- Publishes plan as artifact

#### Stage 3: Deploy with Terraform
- Downloads the Terraform plan
- Deploys build agents using the custom image
- Uses deployment environment for approvals

---

## Packer Configuration

### Basic Structure of `buildagent.pkr.hcl`

```hcl
# Plugin requirements
packer {
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "~> 2.0"
    }
  }
}

# Source defines VM specifications
source "azure-arm" "buildagent" {
  # Azure authentication
  client_id       = var.client_id
  client_secret   = var.client_secret
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
  
  # VM specifications
  os_type         = "Linux"
  image_publisher = "Canonical"
  image_offer     = "0001-com-ubuntu-server-jammy"
  image_sku       = "22_04-lts"
  
  # Azure resources
  managed_image_resource_group_name = var.rg
  managed_image_name                = var.imgname
  
  # Build VM size
  vm_size = var.vm_size
  
  # Location
  location = "eastus"
}

# Build defines provisioning steps
build {
  sources = ["source.azure-arm.buildagent"]
  
  # Option 1: Shell provisioner
  provisioner "shell" {
    inline = [
      "sudo apt-get update",
      "sudo apt-get install -y docker.io git",
    ]
  }
  
  # Option 2: Ansible provisioner
  provisioner "ansible" {
    playbook_file = "./playbook.yml"
    user          = "packer"
  }
}

# Variables
variable "client_id" {
  type = string
}

variable "client_secret" {
  type      = string
  sensitive = true
}

variable "subscription_id" {
  type = string
}

variable "tenant_id" {
  type = string
}

variable "rg" {
  type = string
}

variable "imgname" {
  type = string
}

variable "vm_size" {
  type = string
}
```

### Source Block Explained

The `source` block defines:
- **VM specifications**: Size, OS, base image
- **Azure configuration**: Subscription, resource group, location
- **Authentication**: Service principal credentials

**This tells Packer:** "Create a temporary VM in Azure with these specs"

### Build Block Explained

The `build` block defines:
- **Provisioning steps**: Software installation and configuration
- **Which source to use**: References the source block
- **Provisioner type**: Shell, Ansible, or others

**This tells Packer:** "Run these steps on the VM before capturing the image"

### The Complete Workflow

1. Packer creates a temporary VM (based on `source` specs)
2. Packer runs all the provisioners (installs software)
3. Packer stops the VM and captures it as an **image**
4. Packer deletes the temporary VM
5. You're left with a reusable VM image

---

## Ansible Playbook Example

### Installing AWS CLI and Azure CLI

Save this as `playbook.yml`:

```yaml
---
- name: Install AWS CLI and Azure CLI
  hosts: all
  become: yes
  tasks:
    
    - name: Update apt cache
      apt:
        update_cache: yes
        cache_valid_time: 3600
      
    - name: Install prerequisite packages
      apt:
        name:
          - curl
          - unzip
          - apt-transport-https
          - lsb-release
          - gnupg
          - ca-certificates
        state: present
    
    # Install AWS CLI v2
    - name: Download AWS CLI v2 installer
      get_url:
        url: https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip
        dest: /tmp/awscliv2.zip
        mode: '0644'
    
    - name: Unzip AWS CLI installer
      unarchive:
        src: /tmp/awscliv2.zip
        dest: /tmp/
        remote_src: yes
    
    - name: Install AWS CLI v2
      command: /tmp/aws/install
      args:
        creates: /usr/local/bin/aws
    
    - name: Verify AWS CLI installation
      command: aws --version
      register: aws_version
      changed_when: false
    
    - name: Display AWS CLI version
      debug:
        msg: "{{ aws_version.stdout }}"
    
    # Install Azure CLI
    - name: Download Microsoft signing key
      get_url:
        url: https://packages.microsoft.com/keys/microsoft.asc
        dest: /tmp/microsoft.asc
        mode: '0644'
    
    - name: Add Microsoft signing key
      apt_key:
        file: /tmp/microsoft.asc
        state: present
    
    - name: Add Azure CLI repository
      apt_repository:
        repo: "deb [arch=amd64] https://packages.microsoft.com/repos/azure-cli/ {{ ansible_distribution_release }} main"
        state: present
        filename: azure-cli
    
    - name: Update apt cache after adding Azure repo
      apt:
        update_cache: yes
    
    - name: Install Azure CLI
      apt:
        name: azure-cli
        state: present
    
    - name: Verify Azure CLI installation
      command: az --version
      register: az_version
      changed_when: false
    
    - name: Display Azure CLI version
      debug:
        msg: "{{ az_version.stdout_lines }}"
    
    - name: Clean up temporary files
      file:
        path: "{{ item }}"
        state: absent
      loop:
        - /tmp/awscliv2.zip
        - /tmp/aws
        - /tmp/microsoft.asc
```

### Key Ansible Concepts

| Concept | Description | Example |
|---------|-------------|---------|
| `hosts: all` | Apply to all hosts (Packer passes the temporary VM) | Required in every playbook |
| `become: yes` | Run tasks with sudo privileges | Needed for system packages |
| `register` | Capture command output into a variable | `register: aws_version` |
| `changed_when: false` | Verification commands don't count as changes | For `--version` checks |
| `creates` | Only run if file doesn't exist (idempotency) | `creates: /usr/local/bin/aws` |
| `remote_src: yes` | File is already on remote system | For unarchive task |
| `debug` | Display information during playbook run | Show versions |

### What This Playbook Does

1. **Updates apt cache** - Ensures package lists are current
2. **Installs prerequisites** - Tools needed for CLI installation
3. **Installs AWS CLI v2** - Downloads, extracts, and installs
4. **Installs Azure CLI** - Adds Microsoft repository and installs
5. **Verifies installations** - Checks both CLIs are working
6. **Cleans up** - Removes temporary files

---

## Authentication in Packer + Ansible

### How Authentication Works

When Packer uses Ansible as a provisioner, authentication happens in layers:

#### Layer 1: Azure API Authentication

Packer uses these to create and manage the VM:

```hcl
source "azure-arm" "buildagent" {
  client_id       = var.client_id       # Service Principal App ID
  client_secret   = var.client_secret   # Service Principal Secret
  subscription_id = var.subscription_id # Azure Subscription
  tenant_id       = var.tenant_id       # Azure AD Tenant
}
```

#### Layer 2: SSH Authentication

Packer automatically:
1. Generates temporary SSH keys
2. Adds them to the temporary VM
3. Uses them to connect to the VM
4. Passes the SSH connection to Ansible

```hcl
source "azure-arm" "buildagent" {
  os_type = "Linux"
  # Packer generates temporary SSH keys automatically
  # No manual SSH configuration needed!
}
```

#### Layer 3: Ansible Connection

Ansible uses the SSH connection Packer provides:

```hcl
build {
  sources = ["source.azure-arm.buildagent"]
  
  provisioner "ansible" {
    playbook_file = "./playbook.yml"
    # Ansible "piggybacks" on Packer's SSH connection
    # No separate authentication needed!
  }
}
```

### Authentication Flow Diagram

```
Azure Pipeline
    ↓ (Service Principal credentials)
Packer
    ↓ (Creates VM using Azure API)
Temporary VM in Azure
    ↓ (Packer establishes SSH connection)
Packer SSH Session
    ↓ (Passes SSH connection)
Ansible
    ↓ (Runs playbook over SSH)
Configured VM → Image
```

### Key Points

- **Azure credentials**: Used by Packer to create/manage the VM
- **SSH credentials**: Automatically generated and managed by Packer
- **Ansible authentication**: Handled transparently through Packer's SSH connection
- **No manual SSH setup required**: Packer does it all automatically

---

## Complete Workflow

### End-to-End Process

```
1. Azure Pipeline Triggers
   ↓
2. Install Packer on build agent
   ↓
3. packer init → Download Azure plugin
   ↓
4. packer build → Start image creation
   ↓
5. Packer creates temporary VM in Azure
   ↓
6. Packer establishes SSH connection
   ↓
7. Ansible provisioner runs (via Packer's SSH)
   ↓
8. Software installed (AWS CLI, Azure CLI, etc.)
   ↓
9. Packer captures VM as image
   ↓
10. Packer deletes temporary VM
   ↓
11. Image saved: jc-common-vm-image-<BuildNumber>
   ↓
12. Terraform plans deployment using new image
   ↓
13. Terraform deploys build agents with custom image
```

### Benefits of This Approach

1. **Consistency**: Every build agent has identical software
2. **Speed**: Pre-installed software means faster VM startup
3. **Reliability**: Tested image reduces deployment failures
4. **Immutability**: Images don't change after creation
5. **Repeatability**: Can recreate exact environment anytime

### File Structure

```
project/
├── azure-pipelines.yml           # Pipeline definition
├── 00-jc-buildagent/
│   ├── packer/
│   │   ├── buildagent.pkr.hcl   # Packer configuration
│   │   └── playbook.yml          # Ansible playbook
│   ├── main.tf                   # Terraform main config
│   ├── variables.tf              # Terraform variables
│   └── outputs.tf                # Terraform outputs
```

---

## Common Issues and Solutions

### Issue 1: Packer Not Found

**Error:** `packer: command not found`

**Solution:** Add Packer installation step to pipeline:

```yaml
- script: |
    curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
    sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
    sudo apt-get update && sudo apt-get install packer
  displayName: 'Install Packer'
```

### Issue 2: Plugin Not Found

**Error:** `Plugin not installed`

**Solution:** Ensure `packer init` runs before `packer build`

### Issue 3: Ansible Fails to Connect

**Error:** `Failed to connect to the host via ssh`

**Solution:** Verify the source block has `os_type = "Linux"` and Packer is generating SSH keys

### Issue 4: Authentication Failures

**Error:** `Error authenticating with Azure`

**Solution:** 
- Verify service principal credentials are correct
- Ensure service principal has Contributor role on the subscription
- Check credentials are not expired

---

## Best Practices

### 1. Version Control
- Keep Packer configs in source control
- Use version tags for images
- Document changes in commit messages

### 2. Image Naming
- Include build number: `jc-common-vm-image-$(Build.BuildNumber)`
- Use semantic versioning when appropriate
- Include date/timestamp for easy identification

### 3. Testing
- Test Ansible playbooks locally before using with Packer
- Validate Packer config: `packer validate buildagent.pkr.hcl`
- Use smaller VM sizes during development

### 4. Security
- Store credentials in Azure Key Vault or Pipeline variables
- Use service principals with minimal required permissions
- Rotate credentials regularly
- Never commit secrets to source control

### 5. Optimization
- Minimize image size by cleaning up temp files
- Use specific package versions for reproducibility
- Cache package downloads when possible
- Run apt clean and remove unnecessary packages

### 6. Documentation
- Document installed software and versions
- Maintain changelog for image updates
- Include troubleshooting guides
- Document required Azure permissions

---

## Quick Reference Commands

### Packer Commands
```bash
# Initialize Packer configuration
packer init buildagent.pkr.hcl

# Validate Packer configuration
packer validate buildagent.pkr.hcl

# Build image
packer build buildagent.pkr.hcl

# Build with variables
packer build -var "vm_size=Standard_D2as_v5" buildagent.pkr.hcl

# Build with var file
packer build -var-file="vars.pkrvars.hcl" buildagent.pkr.hcl
```

### Ansible Commands
```bash
# Test playbook syntax
ansible-playbook --syntax-check playbook.yml

# Run playbook (when not using Packer)
ansible-playbook -i inventory playbook.yml

# Dry run
ansible-playbook --check playbook.yml

# Verbose output
ansible-playbook -vvv playbook.yml
```

### Azure CLI Commands
```bash
# List images in resource group
az image list --resource-group jc-infra-common-rg

# Delete old image
az image delete --name jc-common-vm-image-123 --resource-group jc-infra-common-rg

# Show image details
az image show --name jc-common-vm-image-123 --resource-group jc-infra-common-rg
```

---

## Additional Resources

### Official Documentation
- [Packer Documentation](https://www.packer.io/docs)
- [Ansible Documentation](https://docs.ansible.com/)
- [Azure DevOps Pipelines](https://docs.microsoft.com/en-us/azure/devops/pipelines/)
- [Terraform Documentation](https://www.terraform.io/docs)

### Useful Links
- [Packer Azure Builder](https://www.packer.io/docs/builders/azure)
- [Ansible Provisioner for Packer](https://www.packer.io/docs/provisioners/ansible)
- [Azure CLI Installation](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
- [AWS CLI Installation](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)

---

## Conclusion

This workflow combines the power of:
- **Packer**: For creating consistent, reusable VM images
- **Ansible**: For declarative configuration management
- **Terraform**: For infrastructure deployment
- **Azure Pipelines**: For automation and orchestration

Together, they create a robust, automated system for building and deploying infrastructure with pre-configured software, ensuring consistency and reliability across all deployments.
