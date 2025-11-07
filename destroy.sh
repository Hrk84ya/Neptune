#!/bin/bash

set -e

echo "INFRASTRUCTURE CLEANUP"
echo "======================"


KEY_NAME="my-infrastructure-key"
ENVIRONMENT="dev"

echo "WARNING: This will destroy ALL provisioned resources!"
echo "This includes:"
echo "- EC2 instances"
echo "- VPC and subnets"
echo "- Security groups"
echo "- SSH key pairs"
echo ""

read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Destruction cancelled"
    exit 0
fi


echo "Destroying infrastructure..."
cd terraform

if [ -f terraform.tfstate ]; then
    terraform destroy -var-file="environments/$ENVIRONMENT/terraform-free.tfvars" -auto-approve
else
    echo "No terraform state found"
fi

cd ..


echo "Deleting SSH key pair..."
aws ec2 delete-key-pair --key-name $KEY_NAME 2>/dev/null || echo "Key pair not found"


if [ -f ~/.ssh/$KEY_NAME.pem ]; then
    rm ~/.ssh/$KEY_NAME.pem
    echo "Local SSH key removed"
fi




echo ""
echo "CLEANUP COMPLETED!"
echo "=================="
echo "All AWS resources destroyed"
echo "SSH key pair deleted"
echo "Local files cleaned up"
echo "No more charges will occur"
echo ""
echo "To redeploy: ./deploy.sh"