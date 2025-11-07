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
        <h1>Infrastructure Deployment Successful!</h1>
        
        <div class="success">
            EC2 Instance Running Successfully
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
            <li>VPC with public subnets</li>
            <li>EC2 instance with Apache web server</li>
            <li>Security groups configured</li>
            <li>Internet gateway attached</li>
        </ul>
        
        <h3>Technologies Used</h3>
        <ul>
            <li>AWS EC2 (t2.micro - Free Tier)</li>
            <li>Terraform for Infrastructure as Code</li>
            <li>Apache HTTP Server</li>
            <li>Prometheus + Grafana Monitoring</li>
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


              systemctl start firewalld
              systemctl enable firewalld
              firewall-cmd --permanent --add-service=http
              firewall-cmd --permanent --add-port=9090/tcp
              firewall-cmd --permanent --add-port=3000/tcp
              firewall-cmd --permanent --add-port=9100/tcp
              firewall-cmd --reload
              

              useradd --system --shell /bin/false prometheus
              mkdir -p /etc/prometheus /var/lib/prometheus
              chown prometheus:prometheus /etc/prometheus /var/lib/prometheus
              

              cd /tmp
              wget https://github.com/prometheus/prometheus/releases/download/v2.45.0/prometheus-2.45.0.linux-amd64.tar.gz
              tar xzf prometheus-2.45.0.linux-amd64.tar.gz
              cp prometheus-2.45.0.linux-amd64/prometheus /usr/local/bin/
              cp prometheus-2.45.0.linux-amd64/promtool /usr/local/bin/
              chown prometheus:prometheus /usr/local/bin/prometheus /usr/local/bin/promtool
              

              wget https://github.com/prometheus/node_exporter/releases/download/v1.6.0/node_exporter-1.6.0.linux-amd64.tar.gz
              tar xzf node_exporter-1.6.0.linux-amd64.tar.gz
              cp node_exporter-1.6.0.linux-amd64/node_exporter /usr/local/bin/
              chown prometheus:prometheus /usr/local/bin/node_exporter
              

              yum install -y https://dl.grafana.com/oss/release/grafana-10.0.0-1.x86_64.rpm
              

              cat > /etc/prometheus/prometheus.yml << 'PROM'
global:
  scrape_interval: 15s
scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']
  - job_name: 'node'
    static_configs:
      - targets: ['localhost:9100']
PROM
              chown prometheus:prometheus /etc/prometheus/prometheus.yml
              

              cat > /etc/systemd/system/prometheus.service << 'PROMSVC'
[Unit]
Description=Prometheus
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus --config.file /etc/prometheus/prometheus.yml --storage.tsdb.path /var/lib/prometheus/ --web.listen-address=0.0.0.0:9090

[Install]
WantedBy=multi-user.target
PROMSVC
              
              cat > /etc/systemd/system/node_exporter.service << 'NODESVC'
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
NODESVC
              

              systemctl daemon-reload
              systemctl enable prometheus node_exporter grafana-server
              systemctl start prometheus node_exporter grafana-server
              

              sleep 30
              curl -X POST -H "Content-Type: application/json" -d '{
                "name": "Prometheus",
                "type": "prometheus",
                "url": "http://localhost:9090",
                "access": "proxy",
                "isDefault": true
              }' http://admin:admin@localhost:3000/api/datasources || true
              

              EOF

  tags = {
    Name        = "${var.environment}-web-${count.index + 1}"
    Environment = var.environment
    Role        = "webserver"
  }
}
