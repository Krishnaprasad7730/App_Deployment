output "jenkins_instance_id" {
  description = "Jenkins EC2 instance ID"
  value       = aws_instance.jenkins.id
}

output "jenkins_private_ip" {
  description = "Jenkins private IP address"
  value       = aws_instance.jenkins.private_ip
}

output "jenkins_ami_id" {
  description = "Amazon Linux AMI ID"
  value       = data.aws_ami.amazon_linux.id
}
