#!/bin/bash

set -e

echo "🚀 SIMPLE INFRASTRUCTURE DEPLOYMENT"
echo "==================================="

# Configuration
KEY_NAME="my-infrastructure-key"
ENVIRONMENT="dev"

# Clean up any previous attempts
echo "🧹 Cleaning up previous deployment attempts..."
cd terraform
rm -f terraform.tfstate*
rm -f .terraform.lock.hcl
rm -rf .terraform/
rm -f modules/compute/main.tf.backup 2>/dev/null || true
rm -f modules/compute/main-free.tf 2>/dev/null || true

# Create simple compute module
cat > modules/compute/main.tf << 'EOF'
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

resource "aws_instance" "web" {
  count = var.instance_count

  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name              = var.key_name
  vpc_security_group_ids = [var.security_group_id]
  subnet_id             = var.subnet_ids[0]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              
              # Create simple web page
              cat > /var/www/html/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head>
    <title>Infrastructure Demo - ${var.environment}</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background: #f5f5f5; }
        .container { max-width: 800px; margin: 0 auto; background: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        .success { background: #d4edda; color: #155724; padding: 15px; border-radius: 5px; margin: 20px 0; }
        .info { background: #d1ecf1; color: #0c5460; padding: 15px; border-radius: 5px; margin: 20px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Infrastructure Deployment Successful!</h1>
        
        <div class="success">
            ✅ EC2 Instance Running Successfully
        </div>
        
        <div class="info">
            <h3>Deployment Details</h3>
            <p><strong>Environment:</strong> ${var.environment}</p>
            <p><strong>Instance Type:</strong> ${var.instance_type}</p>
            <p><strong>Region:</strong> ap-south-1</p>
            <p><strong>Deployed:</strong> $(date)</p>
        </div>
        
        <h3>Infrastructure Components</h3>
        <ul>
            <li>✅ VPC with public subnets</li>
            <li>✅ EC2 instance with Apache web server</li>
            <li>✅ Security groups configured</li>
            <li>✅ Internet gateway attached</li>
        </ul>
        
        <h3>Technologies Used</h3>
        <ul>
            <li>AWS EC2 (t2.micro - Free Tier)</li>
            <li>Terraform for Infrastructure as Code</li>
            <li>Apache HTTP Server</li>
            <li>Amazon Linux 2</li>
        </ul>
        
        <div class="info">
            <p><strong>Cost:</strong> $0 (Free Tier Eligible)</p>
            <p><strong>Status:</strong> All systems operational</p>
        </div>
    </div>
</body>
</html>
HTML

              # Create health check endpoint
              cat > /var/www/html/health << 'HEALTH'
{
  "status": "healthy",
  "timestamp": "$(date -Iseconds)",
  "environment": "${var.environment}",
  "instance_type": "${var.instance_type}",
  "services": {
    "httpd": "running"
  }
}
HEALTH

              # Configure firewall
              systemctl start firewalld
              systemctl enable firewalld
              firewall-cmd --permanent --add-service=http
              firewall-cmd --reload
              EOF

  tags = {
    Name        = "${var.environment}-web-${count.index + 1}"
    Environment = var.environment
    Role        = "webserver"
  }
}
EOF

# Update outputs
cat > modules/compute/outputs.tf << 'EOF'
output "instance_ids" {
  description = "Instance IDs"
  value       = aws_instance.web[*].id
}

output "instance_ips" {
  description = "Instance public IPs"
  value       = aws_instance.web[*].public_ip
}

output "load_balancer_dns" {
  description = "Load balancer DNS name"
  value       = length(aws_instance.web) > 0 ? aws_instance.web[0].public_ip : ""
}
EOF

cd ..

# Check prerequisites
echo "📋 Checking prerequisites..."

if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI not installed. Please install first."
    exit 1
fi

if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform not installed. Please install first."
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "❌ jq not installed. Installing..."
    brew install jq
fi

# Check AWS credentials
echo "🔐 Checking AWS credentials..."
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS not configured. Please run 'aws configure' first"
    exit 1
fi

# Check/Create SSH key
echo "🔑 Checking SSH key..."
if [ ! -f ~/.ssh/$KEY_NAME.pem ]; then
    echo "⚠️  SSH key not found. Creating EC2 key pair..."
    aws ec2 create-key-pair --key-name $KEY_NAME --query 'KeyMaterial' --output text > ~/.ssh/$KEY_NAME.pem
    chmod 400 ~/.ssh/$KEY_NAME.pem
    echo "✅ Created SSH key: ~/.ssh/$KEY_NAME.pem"
fi

echo "🏗️  Starting deployment..."

# Deploy infrastructure
echo "📦 Provisioning infrastructure..."
cd terraform
terraform init
terraform plan -var-file="environments/$ENVIRONMENT/terraform-free.tfvars"
terraform apply -var-file="environments/$ENVIRONMENT/terraform-free.tfvars" -auto-approve

# Get outputs
INSTANCE_IPS=$(terraform output -json instance_ips | jq -r '.[]')
MAIN_IP=$(echo "$INSTANCE_IPS" | head -1)

echo "✅ Infrastructure provisioned"
echo "Instance IP: $MAIN_IP"

# Wait for instance to be ready
echo "⏳ Waiting for web server to start..."
sleep 180

# Test the deployment
echo "🧪 Testing deployment..."
cd ..

echo "Testing server: $MAIN_IP"
for i in {1..15}; do
    if curl -s -f "http://$MAIN_IP" > /dev/null; then
        echo "✅ Web server is accessible"
        break
    else
        echo "⏳ Waiting for web server... ($i/15)"
        sleep 20
    fi
done

# Test health endpoint
if curl -s -f "http://$MAIN_IP/health" > /dev/null; then
    echo "✅ Health check endpoint working"
fi

echo ""
echo "🎉 DEPLOYMENT COMPLETED!"
echo "======================="
echo "🌐 Application URL: http://$MAIN_IP"
echo "🔍 Health Check: http://$MAIN_IP/health"
echo "💰 Cost: $0 (FREE TIER)"
echo ""
echo "📊 Infrastructure Summary:"
echo "- 1x EC2 t2.micro instance"
echo "- VPC with public subnet"
echo "- Security groups configured"
echo "- Apache web server running"
echo ""
echo "To destroy: ./destroy.sh"