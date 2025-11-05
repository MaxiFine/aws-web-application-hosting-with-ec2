/**
  VPC networking for web-ec2-scenario.
  - Creates VPC with DNS support, Internet Gateway
  - Public subnets (map_public_ip_on_launch=true) and private subnets across 2 AZs
  - Public route table routing 0.0.0.0/0 via IGW
  - Private route table routing 0.0.0.0/0 via NAT Gateway
  - EIP and single NAT Gateway placed in a public subnet

  Inputs: vpc_cidr, public_subnets[], private_subnets[], region, tags
  Outputs (implied/used by parent): vpc_id, vpc_cidr, public_subnet_ids, private_subnet_ids
*/
## MAIN VPC CONFIGURATIONS
resource "aws_vpc" "web_app_scenario_vpc" {
  cidr_block           = var.vpc_cidr
  instance_tenancy     = "default"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = "web-app-ec2-scenario-vpc"
    ResourceName = "VPC"
  })
}


###########
# IGW #####
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.web_app_scenario_vpc.id

  tags = merge(var.tags, {
    Name = "web-app-igw"
    ResourceName = "Internet-Gateway"
  })
}



##################
## SUBNETS CONFIGS
resource "aws_subnet" "public_subnets" {
  for_each = {
    for index, cidr in var.public_subnets :
    "public-${index + 1}" => {
      cidr = cidr
      az   = element(["${var.region}a", "${var.region}b"], index)
    }
  }

  vpc_id                  = aws_vpc.web_app_scenario_vpc.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name          = "Public Subnet ${each.key} | WEB TIER"
    ResourceName  = "Public-Subnet-${each.key}"
    Tier          = "Web"
  })
}

resource "aws_subnet" "private_subnets" {
  for_each = {
    for index, cidr in var.private_subnets :
    "private-${index + 1}" => {
      cidr = cidr
      az   = element(["${var.region}a", "${var.region}b"], index)
    }
  }

  vpc_id                  = aws_vpc.web_app_scenario_vpc.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name          = "Private Subnet ${each.key} | APP TIER"
    ResourceName  = "Private-Subnet-${each.key}"
    Tier          = "App"
  })
}


#####################
#### ROUTE TABLE ####
resource "aws_route_table" "public_route_table" {
  vpc_id = aws_vpc.web_app_scenario_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = merge(var.tags, {
    Name = "Public Route Table"
    ResourceName = "Public-Route-Table"
  })
}


#######################
### ROUTE ASSOC PUBLIC
resource "aws_route_table_association" "public_subnet_association" {
  for_each = aws_subnet.public_subnets

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public_route_table.id
}

###################
## PRIVATE SUBNETS
resource "aws_route_table" "private-route-table" {
  vpc_id = aws_vpc.web_app_scenario_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_1.id 
  }

  tags = merge(var.tags, {
    Name = "Private Route Table"
    ResourceName = "Private-Route-Table"
  })
}

#########################
### ROUTE ASSOCIATIONS
resource "aws_route_table_association" "private_subnet_association" {
  for_each = aws_subnet.private_subnets

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private-route-table.id
}

#######################
## NAT GATEWAY CONFIGS
resource "aws_eip" "eip_nat" {
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "nat-eip1"
    ResourceName = "NAT-EIP"
  })

}

resource "aws_nat_gateway" "nat_1" {
  allocation_id = aws_eip.eip_nat.id
  subnet_id = element(values(aws_subnet.public_subnets)[*].id, 1)

  tags = merge(var.tags, {
    Name = "Nat 1 with eip"
    ResourceName = "NAT-Gateway-1"
  })
}

