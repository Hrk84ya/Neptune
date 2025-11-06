# Simple Infrastructure Automation

## Overview
Simple infrastructure deployment with AWS and Terraform.

## What it creates:
- **VPC**: Isolated network with public subnet
- **EC2**: Single t2.micro instance (FREE TIER)
- **Security Groups**: Web and SSH access
- **Web Server**: Apache with sample application

## Prerequisites
- AWS CLI configured
- Terraform installed
- jq (JSON processor)

## Deploy
```bash
./simple-deploy.sh
```

## Destroy
```bash
./destroy.sh
```

## Cost
**$0** - Uses AWS Free Tier

## Project Structure
```
├── terraform/           # Infrastructure as Code
│   ├── modules/         # VPC, Security, Compute modules
│   └── environments/    # Dev/staging configs
├── simple-deploy.sh     # Deploy script
└── destroy.sh          # Cleanup script
```