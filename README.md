# Terraform AWS Infrastructure Project

This project provisions a minimal AWS environment using **Terraform**.  
It builds a VPC, networking components, a security group, and an **EC2 instance** with automated SSH configuration.

![arch](arch.png)
---

## Project Structure

```text
.
├── datasources.tf          # AMI datasource (Ubuntu image)
├── dev.tfvars              # Variable values for dev environment
├── linux-ssh-config.tpl    # SSH config template for Linux
├── main.tf                 # Main infrastructure resources
├── outputs.tf              # Terraform outputs
├── provider.tf             # AWS provider configuration
├── README.md               # Documentation
├── terraform.tfstate       # Current Terraform state
├── terraform.tfstate.backup
├── terraform.tfvars        # Default variable values
├── userdata.tpl            # User data script for EC2 bootstrap
└── variables.tf            # Input variables
````

---

## Prerequisites

* An AWS account
* AWS CLI installed and configured (`aws configure`)
* Terraform ≥ 1.0 installed
* SSH key pair generated and saved as:

  * Private key: `~/.ssh/dev-key`
  * Public key: `~/.ssh/dev-key.pub`

---

## What This Project Does

1. **Networking**

   * Creates a VPC (`10.123.0.0/16`)
   * Creates a public subnet (`10.123.1.0/24`)
   * Attaches an Internet Gateway
   * Adds a public route table (`0.0.0.0/0` via IGW)
   * Associates the subnet with the route table

2. **Security**

   * Defines a security group that currently allows all ingress/egress
     ⚠️ For production, restrict this to only required ports (e.g., SSH/22 from your IP).

3. **Compute**

   * Fetches the latest Ubuntu AMI (via `datasources.tf`)
   * Creates an EC2 instance:

     * Instance type: `t2.micro`
     * Root volume: 8 GB (gp3)
     * User data bootstrap from `userdata.tpl`

4. **Access**

   * Imports your local public SSH key as an AWS key pair
   * Uses a `local-exec` provisioner with `templatefile` to generate per-instance SSH configs under `~/.ssh/configs/`

---

## 📄 Key Terraform Files

### `main.tf`

Defines the VPC, subnet, IGW, route table, security group, EC2 instance, and provisioners.

### `provider.tf`

Configures AWS provider (region, profile).

### `datasources.tf`

Retrieves the latest Ubuntu AMI using a data source.

### `variables.tf` / `dev.tfvars`

Declares and stores input variables such as region, environment, and OS.

### `userdata.tpl`

Shell script executed on the EC2 instance at first boot (e.g., install packages).

### `linux-ssh-config.tpl`

Template for SSH config entries:

```tpl
Host ${hostname}
    HostName ${hostname}
    User ${user}
    IdentityFile ${Identityfile}
```

---

## Usage

### 1. Initialize Terraform

```bash
terraform init
```

### 2. Validate and format

```bash
terraform fmt
terraform validate
```

### 3. Plan the deployment

```bash
terraform plan -var-file="dev.tfvars"
```

### 4. Apply the configuration

```bash
terraform apply -var-file="dev.tfvars"
```

### 5. Connect to the instance

Your SSH config will be generated at:

```
~/.ssh/configs/ssh-config-<public-ip>
```

To enable it, include the following in `~/.ssh/config`:

```ssh-config
Include ~/.ssh/configs/*
```

Then connect with:

```bash
ssh <public-ip>
```

(no need for `-i`, since `IdentityFile` is defined in the config)

### 6. View outputs

```bash
terraform output
```

Example:

```text
public_ip = "44.200.221.83"
ssh_command = "ssh ubuntu@44.200.221.83"
```

### 7. Destroy resources

```bash
terraform destroy -var-file="dev.tfvars"
```

---

## Terraform Commands

General Terraform commands used in this project:

```bash
# Open interactive console with inline variable
terraform console -var="os=win"

# Open console with variables file
terraform console -var-file="dev.tfvars"

# List resources in state
terraform state list

# Inspect a specific resource in state
terraform state show 'aws_instance.dev_instance'
```

### Refresh-only apply

Refresh the state file with actual cloud resources without making changes:

```bash
terraform apply --refresh-only
```

---

## How to Know the Public IP

Multiple ways to retrieve the instance’s public IP:

```bash
# Open console and query
terraform console
aws_instance.dev_instance.public_ip

# Or inspect via state
terraform state show aws_instance.dev_instance

# Or use outputs (preferred)
terraform output
```
---

## Conclusion

This project demonstrates:

* Building AWS infrastructure step by step with Terraform
* Managing state and destroying resources
* Using data sources and variables
* Bootstrapping EC2 with user data
* Automating SSH access with templates and provisioners