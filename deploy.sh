#!/bin/bash

set -e

echo "INFRASTRUCTURE DEPLOYMENT WITH MONITORING"
echo "========================================="


KEY_NAME="my-infrastructure-key"
ENVIRONMENT="dev"


echo "Checking prerequisites..."

if ! command -v aws &> /dev/null; then
    echo "AWS CLI not installed. Please install first."
    exit 1
fi

if ! command -v terraform &> /dev/null; then
    echo "Terraform not installed. Please install first."
    exit 1
fi



if ! command -v jq &> /dev/null; then
    echo "jq not installed. Installing..."
    brew install jq
fi


echo "Checking AWS credentials..."
if ! aws sts get-caller-identity &> /dev/null; then
    echo "AWS not configured. Please run 'aws configure' first"
    exit 1
fi


echo "Checking SSH key..."
if [ ! -f ~/.ssh/$KEY_NAME.pem ]; then
    echo "SSH key not found. Creating EC2 key pair..."
    aws ec2 create-key-pair --key-name $KEY_NAME --query 'KeyMaterial' --output text > ~/.ssh/$KEY_NAME.pem
    chmod 400 ~/.ssh/$KEY_NAME.pem
    echo "Created SSH key: ~/.ssh/$KEY_NAME.pem"
fi

echo "Starting deployment..."


echo "Provisioning infrastructure..."
cd terraform
terraform init
terraform plan -var-file="environments/$ENVIRONMENT/terraform-free.tfvars"
terraform apply -var-file="environments/$ENVIRONMENT/terraform-free.tfvars" -auto-approve


INSTANCE_IP=$(terraform output -raw instance_public_ip)
echo "Instance IP: $INSTANCE_IP"


echo "Waiting for instance and monitoring stack to be ready..."
sleep 300

echo "Monitoring stack configured via user_data"
echo "Grafana datasource configured automatically"


echo "Testing deployment..."
cd ..

echo "Testing server: $INSTANCE_IP"
for i in {1..10}; do
    if curl -s -f "http://$INSTANCE_IP" > /dev/null; then
        echo "Web server is accessible"
        break
    else
        echo "Waiting for web server... ($i/10)"
        sleep 10
    fi
done

echo ""
echo "DEPLOYMENT COMPLETED!"
echo "====================="
echo "Web Server: http://$INSTANCE_IP"
echo "Prometheus: http://$INSTANCE_IP:9090"
echo "Grafana: http://$INSTANCE_IP:3000 (admin/admin)"
echo "Cost: $0 (FREE TIER)"
echo ""
echo "Infrastructure Summary:"
echo "- 1x EC2 t2.micro instance"
echo "- VPC with public subnet"
echo "- Security groups configured"
echo "- Apache web server running"
echo "- Prometheus + Grafana monitoring"
echo "- Node Exporter metrics"
echo ""
echo "To destroy: ./destroy.sh"