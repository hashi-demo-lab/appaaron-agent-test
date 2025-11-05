#!/bin/bash
# ==============================================================================
# EC2 User Data Script - Nginx Installation and Configuration
# ==============================================================================
# Feature: 001-ec2-nginx-alb
# Implements: FR-002 (Install nginx), FR-003 (Port 80), FR-012 (Auto-start)
# ==============================================================================

set -e

# Log all output for debugging
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

echo "===== Starting nginx installation ====="
echo "Timestamp: $(date)"
echo "Project: ${project_name}"
echo "Environment: ${environment}"

# Update system packages
echo "Updating system packages..."
dnf update -y

# Install nginx
echo "Installing nginx..."
dnf install -y nginx

# Install CloudWatch agent for log shipping
echo "Installing Amazon CloudWatch agent..."
dnf install -y amazon-cloudwatch-agent

# Configure nginx
echo "Configuring nginx..."
cat > /etc/nginx/nginx.conf << 'NGINXCONF'
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log;
pid /run/nginx.pid;

include /usr/share/nginx/modules/*.conf;

events {
    worker_connections 1024;
}

http {
    log_format  main  '$remote_addr - $remote_user [$time_local] "$request" '
                      '$status $body_bytes_sent "$http_referer" '
                      '"$http_user_agent" "$http_x_forwarded_for"';

    access_log  /var/log/nginx/access.log  main;

    sendfile            on;
    tcp_nopush          on;
    tcp_nodelay         on;
    keepalive_timeout   65;
    types_hash_max_size 4096;

    include             /etc/nginx/mime.types;
    default_type        application/octet-stream;

    include /etc/nginx/conf.d/*.conf;

    server {
        listen       80;
        listen       [::]:80;
        server_name  _;
        root         /usr/share/nginx/html;

        # Load configuration files for the default server block.
        include /etc/nginx/default.d/*.conf;

        location / {
            # Simple health check endpoint
            index index.html;
        }

        error_page 404 /404.html;
        location = /404.html {
        }

        error_page 500 502 503 504 /50x.html;
        location = /50x.html {
        }
    }
}
NGINXCONF

# Create custom welcome page with instance information
echo "Creating custom welcome page..."
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
AVAILABILITY_ZONE=$(ec2-metadata --availability-zone | cut -d " " -f 2)
LOCAL_IPV4=$(ec2-metadata --local-ipv4 | cut -d " " -f 2)

cat > /usr/share/nginx/html/index.html << HTMLEOF
<!DOCTYPE html>
<html>
<head>
    <title>Nginx - EC2 Instance</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            max-width: 800px;
            margin: 50px auto;
            padding: 20px;
            background-color: #f5f5f5;
        }
        .container {
            background-color: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        h1 {
            color: #009639;
            border-bottom: 3px solid #009639;
            padding-bottom: 10px;
        }
        .info {
            margin: 20px 0;
            padding: 15px;
            background-color: #f9f9f9;
            border-left: 4px solid #009639;
        }
        .label {
            font-weight: bold;
            color: #333;
        }
        .value {
            color: #666;
            margin-left: 10px;
        }
        .footer {
            margin-top: 30px;
            padding-top: 20px;
            border-top: 1px solid #ddd;
            color: #999;
            font-size: 0.9em;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Nginx Web Server - Running Successfully!</h1>
        
        <div class="info">
            <p><span class="label">Project:</span><span class="value">${project_name}</span></p>
            <p><span class="label">Environment:</span><span class="value">${environment}</span></p>
            <p><span class="label">Instance ID:</span><span class="value">$INSTANCE_ID</span></p>
            <p><span class="label">Availability Zone:</span><span class="value">$AVAILABILITY_ZONE</span></p>
            <p><span class="label">Private IP:</span><span class="value">$LOCAL_IPV4</span></p>
        </div>

        <div class="footer">
            <p>Feature: 001-ec2-nginx-alb | Managed by Terraform</p>
            <p>Infrastructure provisioned in ap-southeast-2 region</p>
        </div>
    </div>
</body>
</html>
HTMLEOF

# Set proper permissions
chown -R nginx:nginx /usr/share/nginx/html
chmod -R 755 /usr/share/nginx/html

# Enable and start nginx service
echo "Enabling nginx service..."
systemctl enable nginx

echo "Starting nginx service..."
systemctl start nginx

# Verify nginx is running
if systemctl is-active --quiet nginx; then
    echo "✓ Nginx is running successfully"
    systemctl status nginx --no-pager
else
    echo "✗ ERROR: Nginx failed to start"
    systemctl status nginx --no-pager
    exit 1
fi

# Configure CloudWatch agent for log shipping
echo "Configuring CloudWatch agent..."
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'CWCONF'
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/nginx/access.log",
            "log_group_name": "/aws/ec2/nginx/access",
            "log_stream_name": "{instance_id}",
            "timezone": "UTC"
          },
          {
            "file_path": "/var/log/nginx/error.log",
            "log_group_name": "/aws/ec2/nginx/error",
            "log_stream_name": "{instance_id}",
            "timezone": "UTC"
          }
        ]
      }
    }
  }
}
CWCONF

# Start CloudWatch agent
echo "Starting CloudWatch agent..."
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -s \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

echo "===== User data script completed successfully ====="
echo "Nginx is serving on port 80"
echo "Timestamp: $(date)"
