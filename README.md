# Infrastructure Automation with Monitoring

## Overview
Complete infrastructure deployment solution using AWS, Terraform, and automated monitoring stack. This project demonstrates Infrastructure as Code (IaC) best practices with integrated monitoring capabilities.

## Architecture

### Infrastructure Components
- **VPC**: Isolated network environment with public subnets across multiple AZs
- **EC2 Instance**: Single t2.micro instance (AWS Free Tier eligible)
- **Security Groups**: Configured for web traffic, SSH access, and monitoring ports
- **Internet Gateway**: Provides internet connectivity
- **Route Tables**: Manages traffic routing for public subnets

### Monitoring Stack
- **Prometheus**: Metrics collection and storage (port 9090)
- **Grafana**: Data visualization and dashboards (port 3000)
- **Node Exporter**: System metrics collection (port 9100)
- **Apache**: Web server with health endpoints (port 80)

### Automation Features
- **Terraform Modules**: Modular infrastructure design
- **User Data Scripts**: Automated software installation
- **Environment Configurations**: Separate configs for dev/staging
- **Health Checks**: Built-in monitoring and status endpoints

## Prerequisites

### Required Software
- **AWS CLI**: Version 2.x or higher
- **Terraform**: Version 1.0 or higher
- **jq**: JSON processor for parsing outputs
- **curl**: For testing endpoints (usually pre-installed)

### AWS Setup
1. Configure AWS credentials:
   ```bash
   aws configure
   ```
2. Ensure your AWS account has:
   - EC2 permissions
   - VPC permissions
   - IAM permissions for key pair creation

### Installation Commands
```bash
# macOS
brew install awscli terraform jq

# Ubuntu/Debian
sudo apt update
sudo apt install awscli terraform jq

# CentOS/RHEL
sudo yum install awscli terraform jq
```

## Deployment

### Quick Start
```bash
./deploy.sh
```

### What Happens During Deployment
1. **Prerequisites Check**: Validates required tools and AWS credentials
2. **SSH Key Management**: Creates EC2 key pair if not exists
3. **Infrastructure Provisioning**: Deploys VPC, subnets, security groups, and EC2
4. **Software Installation**: Installs Apache, Prometheus, Grafana, Node Exporter
5. **Service Configuration**: Configures monitoring stack and starts services
6. **Health Verification**: Tests web server accessibility

### Deployment Time
- Infrastructure provisioning: ~2-3 minutes
- Software installation: ~3-5 minutes
- Total deployment time: ~5-8 minutes

## Access Points

After successful deployment:

- **Web Application**: `http://[instance-ip]`
  - Main application interface
  - Deployment status and system information

- **Prometheus**: `http://[instance-ip]:9090`
  - Metrics collection interface
  - Query system metrics and application data
  - Default targets: localhost:9090, localhost:9100

- **Grafana**: `http://[instance-ip]:3000`
  - Username: `admin`
  - Password: `admin`
  - Pre-configured Prometheus datasource
  - System monitoring dashboards

- **Health Check**: `http://[instance-ip]/health`
  - JSON endpoint for system status
  - Service health verification

## Monitoring Capabilities

### Prometheus Metrics
- System CPU, memory, disk usage
- Network statistics
- Process monitoring
- Custom application metrics

### Grafana Dashboards
- Real-time system performance
- Resource utilization trends
- Service availability status
- Custom alerting (configurable)

### Health Endpoints
- `/health`: JSON status response
- Service dependency checks
- Automated monitoring integration

## Configuration

### Environment Variables
Located in `terraform/environments/`:

- **dev/terraform-free.tfvars**: Free tier configuration
- **staging/terraform.tfvars**: Staging environment settings

### Key Configuration Options
```hcl
aws_region = "ap-south-1"
instance_type = "t2.micro"
instance_count = 1
vpc_cidr = "10.0.0.0/16"
```

### Security Groups
- Port 22: SSH access
- Port 80: HTTP traffic
- Port 443: HTTPS traffic
- Port 3000: Grafana interface
- Port 9090: Prometheus interface
- Port 9100: Node Exporter metrics

## Project Structure

```
├── terraform/
│   ├── main.tf                 # Main configuration
│   ├── variables.tf            # Input variables
│   ├── outputs.tf              # Output values
│   ├── modules/
│   │   ├── vpc/               # VPC module
│   │   │   ├── main.tf        # VPC resources
│   │   │   ├── variables.tf   # VPC variables
│   │   │   └── outputs.tf     # VPC outputs
│   │   ├── security/          # Security groups
│   │   │   ├── main.tf        # Security rules
│   │   │   ├── variables.tf   # Security variables
│   │   │   └── outputs.tf     # Security outputs
│   │   └── compute/           # EC2 instances
│   │       ├── main.tf        # Instance configuration
│   │       ├── variables.tf   # Compute variables
│   │       └── outputs.tf     # Instance outputs
│   └── environments/
│       ├── dev/
│       │   └── terraform-free.tfvars
│       └── staging/
│           └── terraform.tfvars
├── deploy.sh                  # Main deployment script
├── destroy.sh                 # Cleanup script
├── README.md                  # This file
└── .gitignore                 # Git ignore rules
```

## Cost Information

### AWS Free Tier Usage
- **EC2 t2.micro**: 750 hours/month (free for 12 months)
- **EBS Storage**: 30GB (free for 12 months)
- **Data Transfer**: 15GB outbound (free for 12 months)
- **VPC**: No additional charges

### Estimated Monthly Cost
- **Free Tier**: $0.00
- **After Free Tier**: ~$8-12/month (t2.micro + storage)

## Troubleshooting

### Common Issues

1. **AWS Credentials Not Configured**
   ```bash
   aws configure
   # Enter your Access Key ID, Secret Access Key, and region
   ```

2. **Terraform State Issues**
   ```bash
   cd terraform
   terraform init
   terraform refresh
   ```

3. **SSH Connection Problems**
   ```bash
   # Check key permissions
   chmod 400 ~/.ssh/my-infrastructure-key.pem
   ```

4. **Service Not Accessible**
   - Wait 5-10 minutes for full deployment
   - Check security group rules
   - Verify instance is running


## Cleanup

### Complete Destruction
```bash
./destroy.sh
```

### What Gets Destroyed
- All EC2 instances
- VPC and associated networking
- Security groups
- SSH key pairs (local and AWS)
- Terraform state files


## Advanced Usage

### Custom Configurations

1. **Multi-Environment Deployment**
   ```bash
   # Deploy to staging
   cd terraform
   terraform apply -var-file="environments/staging/terraform.tfvars"
   ```

2. **Scaling Instances**
   ```hcl
   # In terraform.tfvars
   instance_count = 3
   instance_type = "t3.small"
   ```

3. **Custom Monitoring**
   - Add custom Prometheus targets
   - Configure Grafana dashboards
   - Set up alerting rules

### Integration Options

- **CI/CD Pipelines**: Integrate with GitHub Actions, Jenkins
- **Monitoring**: Connect to external monitoring systems
- **Logging**: Forward logs to CloudWatch, ELK stack
- **Backup**: Implement automated backup strategies

## Security Considerations

### Best Practices Implemented
- Least privilege security groups
- SSH key-based authentication
- Environment-specific configurations
- No hardcoded credentials

### Additional Security Measures
- Enable CloudTrail logging
- Implement VPC Flow Logs
- Use AWS Systems Manager for access
- Regular security updates

## Contributing

1. Fork the repository
2. Create feature branch
3. Make changes
4. Test deployment
5. Submit pull request

## License

This project is open source and available under the [MIT License](LICENSE).

## Support

For issues and questions:
1. Check troubleshooting section
2. Review AWS documentation
3. Consult Terraform documentation
4. Open GitHub issue with details

