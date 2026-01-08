output "instance_ip" {
  description = "Public IP address of the instance"
  value       = aws_eip.eboost.public_ip
}

output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.eboost.id
}

output "instance_dns" {
  description = "Public DNS name of the instance"
  value       = aws_instance.eboost.public_dns
}

output "ssh_security_group_id" {
  description = "SSH security group ID"
  value       = aws_security_group.ssh.id
}

output "web_security_group_id" {
  description = "Web (HTTP/HTTPS) security group ID"
  value       = aws_security_group.web.id
}

output "mqtt_security_group_id" {
  description = "MQTT security group ID"
  value       = aws_security_group.mqtt.id
}

output "internal_security_group_id" {
  description = "Internal services security group ID"
  value       = aws_security_group.internal.id
}


output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}