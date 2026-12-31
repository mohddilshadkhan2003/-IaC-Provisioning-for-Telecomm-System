resource "aws_instance" "telecom_instance" {
  ami                         = var.ami_id != "" ? var.ami_id : data.aws_ami.amazon_linux_2023.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.telecom_subnet.id
  vpc_security_group_ids      = [aws_security_group.telecom_sg.id]
  associate_public_ip_address = true
  key_name                    = var.key_name != "" ? var.key_name : null

  user_data = <<-EOF
              #!/bin/bash
              dnf install -y docker
              systemctl enable --now docker
              usermod -aG docker ec2-user
              EOF

  metadata_options {
    http_tokens = "required"
  }

  tags = merge(local.common_tags, {
    Name = var.instance_name
  })
}
