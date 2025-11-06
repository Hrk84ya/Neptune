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
