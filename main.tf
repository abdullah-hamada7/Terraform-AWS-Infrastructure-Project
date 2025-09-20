resource "aws_vpc" "main" {
  cidr_block           = "10.123.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "dev-vpc"
  }
}

resource "aws_subnet" "dev_subnet" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.123.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true #  (Optional) Specify true to indicate that instances launched into the subnet should be assigned a public IP address. Default is false.
  tags = {
    Name = "dev-subnet"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "dev-igw"
  }

}

resource "aws_route_table" "public-rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = {
    Name = "dev-public-rt"
  }
}

resource "aws_route_table_association" "dev-rt-assoc" {
  subnet_id      = aws_subnet.dev_subnet.id
  route_table_id = aws_route_table.public-rt.id
}

resource "aws_security_group" "dev_sg" {
  vpc_id      = aws_vpc.main.id
  description = "Dev security group"

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "dev-sg"
  }
}

resource "aws_instance" "dev_instance" {
  ami                    = data.aws_ami.server_ami.id
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.dev_subnet.id
  vpc_security_group_ids = [aws_security_group.dev_sg.id]
  key_name               = aws_key_pair.dev_key.key_name
  user_data              = file("userdata.tpl")

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  tags = {
    Name = "dev-instance"
  }

  provisioner "local-exec" {
    command = "echo '${templatefile("${var.os}-ssh-config.tpl", {
      hostname     = self.public_ip
      user         = "ubuntu"
      Identityfile = "/home/abdullah/.ssh/dev-key"
    })}' > ~/.ssh/configs/ssh-config-${self.public_ip}"

    interpreter = var.os == "linux" ? ["/bin/bash", "-c"] : ["powershell", "-Command"]
  }
}
resource "aws_key_pair" "dev_key" {
  key_name   = "dev-key"
  public_key = file("~/.ssh/dev-key.pub")
}