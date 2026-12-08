
provider "aws" {
  region = var.aws_region
}

# 1. Create VPC
resource "aws_vpc" "test_vpc" {
  cidr_block           = var.aws_vpc
  instance_tenancy     = "default"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "test-vpc"
  }
}

# 2. Create and attach Internet Gateway
resource "aws_internet_gateway" "myvpc_igw" {
  vpc_id = aws_vpc.test_vpc.id

  tags = {
    Name = "myvpc-igw"
  }
}

# 3. Create Public Subnet
resource "aws_subnet" "myvpc_public" {
  vpc_id                  = aws_vpc.test_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "myvpc-public-subnet"
  }
}

# 4. Create Private Subnet
resource "aws_subnet" "myvpc_private" {
  vpc_id            = aws_vpc.test_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "ap-south-1a"

  tags = {
    Name = "myvpc-private-subnet"
  }
}

# 5. Create Elastic IP for NAT Gateway
resource "aws_eip" "nat_eip" {
  domain = "vpc"

  tags = {
    Name = "nat-eip"
  }
}

# 6. Create NAT Gateway in Public Subnet
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.myvpc_public.id

  tags = {
    Name = "main-nat-gw"
  }

  depends_on = [aws_internet_gateway.myvpc_igw]
}

# 7. Create Public Route Table
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.test_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myvpc_igw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# 8. Create Private Route Table
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.test_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "private-route-table"
  }
}

# 9. Associate Public Subnet with Public Route Table
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.myvpc_public.id
  route_table_id = aws_route_table.public_rt.id
}

# 10. Associate Private Subnet with Private Route Table
resource "aws_route_table_association" "private_assoc" {
  subnet_id      = aws_subnet.myvpc_private.id
  route_table_id = aws_route_table.private_rt.id
}

# Create Security Group allowing Port 22 and Port 8080
resource "aws_security_group" "jenkins_sg" {
  name        = "allow-ssh-8080"
  description = "Allow inbound SSH (22) and custom web traffic (8080)"
  vpc_id = aws_vpc.test_vpc.id

  # Allow Port 22 (SSH)
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Tip: Replace with your IP (e.g., "203.0.113.5/32") for better security
  }

  # Allow Port 8080
  ingress {
    description = "Application port 8080"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
# Allow all outbound traffic (required so the server can download updates/packages)
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "jenkins-sg"
  }
}


#create ec2 instance
resource "aws_instance" "jenkins_server" {
    ami = var.ami_img
    instance_type = "t3.micro"
    subnet_id = aws_subnet.myvpc_public.id
    vpc_security_group_ids = [aws_security_group.jenkins_sg.id]
    associate_public_ip_address = true

    tags = {
        name = "jenkins-server"
    }
}