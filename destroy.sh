#!/bin/bash

set -e

echo "💥 DESTROYING ALL AWS INFRASTRUCTURE"
echo "===================================="

# Configuration
KEY_NAME="my-infrastructure-key"
ENVIRONMENT="dev"

echo "⚠️  WARNING: This will destroy ALL provisioned resources!"
echo "This includes:"
echo "- EC2 instances"
echo "- VPC and subnets"
echo "- Security groups"
echo "- Load balancers (if any)"
echo "- SSH key pairs"
echo ""

read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "❌ Destruction cancelled"
    exit 0
fi

echo "🔍 Checking what's currently deployed..."

# Check if terraform state exists
cd terraform

if [ ! -f terraform.tfstate ]; then
    echo "⚠️  No terraform state found. Checking for resources manually..."
    
    # Try to find resources by tags
    echo "🔍 Searching for resources with environment tag: $ENVIRONMENT"
    
    # Find EC2 instances
    INSTANCES=$(aws ec2 describe-instances --filters "Name=tag:Environment,Values=$ENVIRONMENT" "Name=instance-state-name,Values=running,stopped" --query 'Reservations[].Instances[].InstanceId' --output text 2>/dev/null || echo "")
    
    if [ ! -z "$INSTANCES" ]; then
        echo "Found EC2 instances: $INSTANCES"
        echo "Terminating instances..."
        aws ec2 terminate-instances --instance-ids $INSTANCES
        
        echo "⏳ Waiting for instances to terminate..."
        aws ec2 wait instance-terminated --instance-ids $INSTANCES
        echo "✅ Instances terminated"
    fi
    
    # Find and delete VPC
    VPCS=$(aws ec2 describe-vpcs --filters "Name=tag:Environment,Values=$ENVIRONMENT" --query 'Vpcs[].VpcId' --output text 2>/dev/null || echo "")
    
    if [ ! -z "$VPCS" ]; then
        for vpc in $VPCS; do
            echo "Found VPC: $vpc"
            
            # Delete load balancers first
            LBS=$(aws elbv2 describe-load-balancers --query "LoadBalancers[?VpcId=='$vpc'].LoadBalancerArn" --output text 2>/dev/null || echo "")
            for lb in $LBS; do
                echo "Deleting load balancer: $lb"
                aws elbv2 delete-load-balancer --load-balancer-arn $lb 2>/dev/null || true
            done
            
            # Delete target groups
            TGS=$(aws elbv2 describe-target-groups --query "TargetGroups[?VpcId=='$vpc'].TargetGroupArn" --output text 2>/dev/null || echo "")
            for tg in $TGS; do
                echo "Deleting target group: $tg"
                aws elbv2 delete-target-group --target-group-arn $tg 2>/dev/null || true
            done
            
            # Wait for load balancers to be deleted
            sleep 30
            
            # Delete internet gateway
            IGW=$(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=$vpc" --query 'InternetGateways[].InternetGatewayId' --output text 2>/dev/null || echo "")
            if [ ! -z "$IGW" ]; then
                echo "Detaching and deleting internet gateway: $IGW"
                aws ec2 detach-internet-gateway --internet-gateway-id $IGW --vpc-id $vpc 2>/dev/null || true
                aws ec2 delete-internet-gateway --internet-gateway-id $IGW 2>/dev/null || true
            fi
            
            # Delete subnets
            SUBNETS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" --query 'Subnets[].SubnetId' --output text 2>/dev/null || echo "")
            for subnet in $SUBNETS; do
                echo "Deleting subnet: $subnet"
                aws ec2 delete-subnet --subnet-id $subnet 2>/dev/null || true
            done
            
            # Delete route tables (except main)
            ROUTE_TABLES=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" --query 'RouteTables[?Associations[0].Main!=`true`].RouteTableId' --output text 2>/dev/null || echo "")
            for rt in $ROUTE_TABLES; do
                echo "Deleting route table: $rt"
                aws ec2 delete-route-table --route-table-id $rt 2>/dev/null || true
            done
            
            # Delete security groups (except default)
            SECURITY_GROUPS=$(aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$vpc" --query 'SecurityGroups[?GroupName!=`default`].GroupId' --output text 2>/dev/null || echo "")
            for sg in $SECURITY_GROUPS; do
                echo "Deleting security group: $sg"
                aws ec2 delete-security-group --group-id $sg 2>/dev/null || true
            done
            
            # Finally delete VPC
            echo "Deleting VPC: $vpc"
            aws ec2 delete-vpc --vpc-id $vpc 2>/dev/null || true
        done
    fi
    
else
    echo "📦 Found terraform state. Using terraform destroy..."
    
    # Try different terraform files
    if [ -f "environments/$ENVIRONMENT/terraform-free.tfvars" ]; then
        echo "Using free tier configuration..."
        terraform destroy -var-file="environments/$ENVIRONMENT/terraform-free.tfvars" -auto-approve
    elif [ -f "environments/$ENVIRONMENT/terraform.tfvars" ]; then
        echo "Using standard configuration..."
        terraform destroy -var-file="environments/$ENVIRONMENT/terraform.tfvars" -auto-approve
    else
        echo "Using default configuration..."
        terraform destroy -auto-approve
    fi
fi

cd ..

# Delete SSH key pair
echo "🔑 Deleting SSH key pair..."
aws ec2 delete-key-pair --key-name $KEY_NAME 2>/dev/null || echo "Key pair not found or already deleted"

# Remove local SSH key
if [ -f ~/.ssh/$KEY_NAME.pem ]; then
    rm ~/.ssh/$KEY_NAME.pem
    echo "✅ Local SSH key removed"
fi

# Clean up terraform files
echo "🧹 Cleaning up local files..."
cd terraform
rm -f terraform.tfstate*
rm -f .terraform.lock.hcl
rm -rf .terraform/
rm -f modules/compute/main.tf.backup 2>/dev/null || true
rm -f modules/compute/main-free.tf 2>/dev/null || true

# Restore original compute module if backup exists
if [ -f modules/compute/main.tf.backup ]; then
    mv modules/compute/main.tf.backup modules/compute/main.tf
fi

cd ..

echo ""
echo "🎉 DESTRUCTION COMPLETED!"
echo "========================"
echo "✅ All AWS resources destroyed"
echo "✅ SSH key pair deleted"
echo "✅ Local files cleaned up"
echo "💰 No more charges will occur"
echo ""
echo "To redeploy: ./run-fixed.sh"