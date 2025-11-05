output "vpc_id" {
  value = aws_vpc.web_app_scenario_vpc.id

}

output "vpc_cidr" {
  value = aws_vpc.web_app_scenario_vpc.cidr_block
  
}

output "igw" {
  value = aws_internet_gateway.igw.id
}

output "nat_1_id" {
  value = aws_nat_gateway.nat_1.id
}

output "eipid" {
  value = aws_eip.eip_nat.id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = [for subnet in aws_subnet.private_subnets : subnet.id]
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = [for subnet in aws_subnet.public_subnets : subnet.id]
}
