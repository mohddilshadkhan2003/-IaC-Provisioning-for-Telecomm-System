# Telecom Infrastructure Provisioning

A learning and portfolio project that provisions a small AWS web-hosting environment with Terraform and serves a static telecom infrastructure landing page with NGINX in Docker.

This repository is an infrastructure demo, not a telecom network, mobile core, radio access network, or production hosting platform. It is intended to show how infrastructure can be described, reviewed, and provisioned as code.

## What this repository does

There are two ways to run the landing page:

1. **Local demo:** Docker builds the NGINX image from `Dockerfile` and serves `index.html` on your workstation.
2. **AWS demo:** Terraform creates a VPC, public subnet, internet gateway, route table, security group, and an EC2 instance with Docker installed. The GitHub Actions deployment workflow can publish the image to Docker Hub and run it on that instance.

Terraform provisions the host and network; it does not create a telecom service or automatically deploy the image. The optional GitHub Actions deployment workflow handles the image deployment after the AWS host exists and is reachable.

## Architecture

```mermaid
flowchart LR
    Dev[Developer] --> Repo[GitHub repository]
    Repo --> TF[Terraform configuration]
    TF --> AWS[AWS provider]
    AWS --> VPC[VPC and public subnet]
    VPC --> SG[Security group]
    SG --> EC2[Amazon Linux 2023 EC2]
    EC2 --> Docker[Docker Engine]
    Docker --> NGINX[NGINX container]
    NGINX --> Page[index.html]
    Dev --> Local[Local Docker run]
    Local --> NGINX
```

## Components

| Path | Purpose |
| --- | --- |
| `providers.tf` | Terraform and AWS provider requirements, provider configuration, and common tags |
| `variables.tf` | Configurable AWS, network, instance, and access settings |
| `network.tf` | Amazon Linux 2023 image lookup, VPC, subnet, routing, internet gateway, and security group |
| `compute.tf` | EC2 instance and first-boot Docker installation |
| `outputs.tf` | Instance, network, and security group values shown after apply |
| `terraform.tfvars.example` | Safe starter values to copy into a local, ignored `terraform.tfvars` |
| `Dockerfile` | NGINX image definition for the static page |
| `index.html` | Static project landing page |
| `.github/workflows/terraform-validation.yml` | Terraform format, initialization, and validation checks |
| `.github/workflows/deploy.yml` | Optional Docker Hub image build/push and SSH deployment on pushes to `main` |

## Prerequisites

For the local demo:

- Docker Engine/Desktop

For AWS provisioning:

- Terraform CLI 1.5 or newer
- AWS CLI credentials for an account allowed to create EC2 and VPC resources
- An AWS region with capacity for the selected instance type

For the optional GitHub Actions deployment:

- A Docker Hub repository and credentials
- An EC2 key pair and private key for the deployment workflow
- Network access from the GitHub Actions runner to the EC2 instance on SSH (port 22)
- The EC2 security group configured to allow that SSH source; prefer a self-hosted runner with a stable egress IP rather than opening SSH to the internet

## Run the landing page locally

Build and start the container:

```bash
docker build -t telecom-iac-demo .
docker run --rm --name telecom-iac-demo -p 8080:80 telecom-iac-demo
```

Open [http://localhost:8080](http://localhost:8080). Stop the foreground container with `Ctrl+C`.

## Provision AWS infrastructure

1. Configure credentials using an AWS profile, environment variables, or your organization's credential mechanism. For a local profile:

   ```bash
   aws configure
   ```

2. Create your local variable file and restrict SSH to an address you trust:

   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

   Edit `terraform.tfvars`, especially `allowed_ssh_cidr`. Replace the documentation-only example address with your public IPv4 address in `/32` notation, for example `198.51.100.24/32`. Never use `0.0.0.0/0` for SSH.

3. Initialize and check the configuration:

   ```bash
   terraform init
   terraform fmt -check -recursive
   terraform validate
   ```

4. Review the infrastructure changes before creating anything:

   ```bash
   terraform plan -var-file=terraform.tfvars
   ```

5. Apply the reviewed plan:

   ```bash
   terraform apply -var-file=terraform.tfvars
   ```

Terraform prints the instance's `public_ip` and `public_dns` outputs. The instance is configured to run Docker, but the landing-page container is deployed separately; see [Deploy from GitHub Actions](#deploy-from-github-actions).

### Common variables

| Variable | Default | Description |
| --- | --- | --- |
| `aws_region` | `ap-south-1` | AWS region for the provider and subnet |
| `environment` | `demo` | Environment tag value |
| `instance_name` | `telecom-iac-demo` | EC2 Name tag |
| `instance_type` | `t3.micro` | EC2 instance type |
| `ami_id` | Latest Amazon Linux 2023 | Optional AMI override |
| `key_name` | Empty | Existing EC2 key pair name; needed for SSH deployment |
| `vpc_cidr` | `10.0.0.0/16` | VPC address range |
| `subnet_cidr` | `10.0.1.0/24` | Public subnet address range |
| `allowed_ssh_cidr` | `127.0.0.1/32` | Allowed SSH IPv4 CIDR; set this explicitly for remote access |
| `allowed_http_cidr` | `0.0.0.0/0` | Allowed HTTP clients |
| `allowed_https_cidr` | `0.0.0.0/0` | Allowed HTTPS clients |

HTTP/HTTPS rules are exposed by default for the demo. This configuration does not set up TLS certificates or an HTTPS listener in the container; production deployments need a properly configured TLS termination layer and appropriately restricted ingress.

## Deploy from GitHub Actions

`.github/workflows/deploy.yml` runs on pushes to `main`. It builds the Docker image, pushes it to Docker Hub, then connects to EC2 over SSH and replaces the running container on port 80.

Configure these repository Actions secrets before relying on the workflow:

| Secret | Value |
| --- | --- |
| `DOCKER_USERNAME` | Docker Hub username |
| `DOCKER_PASSWORD` | Docker Hub access token or password |
| `EC2_HOST` | EC2 public DNS name or IP address |
| `EC2_SSH_KEY` | Private key for the EC2 key pair |

Set Terraform's `key_name` to the corresponding EC2 key pair. The workflow logs in as `ec2-user`; its runner must be allowed by the instance security group's `allowed_ssh_cidr`. Since GitHub-hosted runner egress addresses can change, a self-hosted runner with a stable address is the safer option. The workflow does not provision AWS infrastructure and will fail until the host, credentials, Docker Hub access, and network path are ready.

## Validate changes

The Terraform validation workflow runs `terraform fmt -check -recursive`, initializes Terraform without a backend, and runs `terraform validate` on pushes and pull requests targeting its configured branches.

When developing locally, run the same Terraform checks from the repository root. Docker can also be smoke-tested with the local run steps above.

## State and cleanup

Terraform state contains resource identifiers and may contain sensitive infrastructure data. This demo uses local state by default; do not commit `.tfstate` files, credentials, or your local `terraform.tfvars`. For team or production use, configure a secured remote backend with locking and access controls before applying.

To remove resources created by Terraform:

```bash
terraform destroy -var-file=terraform.tfvars
```

Review the destroy plan and confirm the resources belong to this demo before approving. The Docker Hub image is not removed by `terraform destroy`.

## Security and production boundaries

- The default SSH source only permits localhost, so set a trusted source before remote administration.
- The EC2 instance has a public IP and public subnet route; restrict ingress and egress for real deployments.
- The example is single-instance and single-AZ, with no autoscaling, load balancer, monitoring, backups, or remote state.
- The deployment workflow uses SSH and Docker Hub credentials. Store credentials as GitHub Actions secrets and use least-privilege tokens.
- No real telecom workloads, subscriber data, network functions, or availability guarantees are included.

## Reference documents

- [Infrastructure provisioning report](./IaC%20Provisioning%20Telecomm%20Report1.pdf)
- [Telecom high-level design document](./Telecomm_HLD_DOCX.pdf)
