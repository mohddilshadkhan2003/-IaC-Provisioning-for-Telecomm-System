output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.telecom_instance.id
}

output "public_ip" {
  description = "Public IP address of the EC2 instance"
  value       = aws_instance.telecom_instance.public_ip
}

output "public_dns" {
  description = "Public DNS name of the EC2 instance"
  value       = aws_instance.telecom_instance.public_dns
}

output "vpc_id" {
  description = "The VPC ID created for the telecom system"
  value       = aws_vpc.telecom_vpc.id
}

output "security_group_id" {
  description = "Security group attached to the instance"
  value       = aws_security_group.telecom_sg.id
}
