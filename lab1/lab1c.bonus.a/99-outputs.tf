# Explanation: Outputs are your mission report—what got built and where to find it.
output "arma_lab_vpc_id" {
  value = aws_vpc.arma_lab_vpc01.id
}


output "arma_lab_public_subnet_ids" {
  value = aws_subnet.arma_lab_public_subnets[*].id
}


output "arma_lab_private_subnet_ids" {
  value = aws_subnet.arma_lab_private_subnets[*].id
}


output "arma_lab_ec2_instance_id" {
  value = aws_instance.arma_lab_ec201.id
}


output "arma_lab_rds_endpoint" {
  value = aws_db_instance.arma_lab_rds01.address
}


output "arma_lab_sns_topic_arn" {
  value = aws_sns_topic.arma_lab_sns_topic01.arn
}


output "arma_lab_log_group_name" {
  value = aws_cloudwatch_log_group.arma_lab_log_group01.name
}
