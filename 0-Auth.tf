provider "aws" {
  region  = "us-west-2"
  profile = "default"
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}


# ssh -i "keylab1.3.pem" ec2-user@35.88.46.221 or whatever your public IP is on the output
# sudo cat /var/lib/jenkins/secrets/initialAdminPassword -grab your password for jenkins setup
# type "exit" to exit the ssh session

# ------------------------------------------------------------------
# NOTES FOR YOU (Reference)
# ------------------------------------------------------------------
# in order to find this ssh link clck your ec2 then click connect, then ssh clinet and after that copy under "Example"
# SSH Command: ssh -i "keylab1.3.pem" ec2-user@<PUBLIC_IP>
# Get Password: sudo cat /var/lib/jenkins/secrets/initialAdminPassword
# ------------------------------------------------------------------

# 1. Get the latest Amazon Linux 2023 (Kernel 6.12)
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    # UPDATED: Specifically looking for Kernel 6.12 as you requested
    values = ["al2023-ami-2023.*-kernel-6.12-x86_64"]
  }
}

# 2. Create a Security Group (Firewall)
resource "aws_security_group" "jenkins_sg" {
  name        = "jenkins-security-group"
  description = "Allow SSH and Jenkins Traffic"

  # Allow SSH (Port 22)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }

  # Allow Jenkins (Port 8080)
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 3. Create the EC2 Instance
resource "aws_instance" "jenkins_server" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = "t3.small"
  
  # Attach the Security Group
  vpc_security_group_ids = [aws_security_group.jenkins_sg.id]

  # CRITICAL UPDATE: This allows you to SSH in with your existing key
  key_name = "keylab1.3" 

  # NOTE: If you want this in your "Shared Services" VPC, 
  # you must uncomment and add your subnet ID below:
  # subnet_id = "subnet-xxxxxxxx"

  tags = {
    Name = "Jenkins-Server-Terraform"
  }

  # -------------------------------------------------------
  # User Data Script (Installs Jenkins)
  # -------------------------------------------------------
  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install java-17-amazon-corretto -y
              wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
              rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
              dnf install jenkins -y
              systemctl enable jenkins
              systemctl start jenkins
              EOF
}

# 4. Print the URL
output "jenkins_url" {
  value = "http://${aws_instance.jenkins_server.public_ip}:8080"
}