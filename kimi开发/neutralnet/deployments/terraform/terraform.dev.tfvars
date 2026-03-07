# Development Environment Variables
# 开发环境变量配置

environment = "dev"
aws_region  = "us-east-1"

vpc_cidr           = "10.1.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b"]
private_subnet_cidrs = ["10.1.1.0/24", "10.1.2.0/24"]
public_subnet_cidrs  = ["10.1.101.0/24", "10.1.102.0/24"]

node_group_desired_size = 2
node_group_min_size     = 1
node_group_max_size     = 5
node_instance_types     = ["t3.medium", "t3.large"]

db_instance_class  = "db.t3.micro"
redis_node_type    = "cache.t3.micro"
