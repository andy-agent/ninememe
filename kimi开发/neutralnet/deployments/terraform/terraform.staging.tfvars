# Staging Environment Variables
# 预发布环境变量配置

environment = "staging"
aws_region  = "us-east-1"

vpc_cidr           = "10.2.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
private_subnet_cidrs = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
public_subnet_cidrs  = ["10.2.101.0/24", "10.2.102.0/24", "10.2.103.0/24"]

node_group_desired_size = 3
node_group_min_size     = 2
node_group_max_size     = 8
node_instance_types     = ["m6i.xlarge", "m6i.2xlarge"]

db_instance_class  = "db.t3.medium"
redis_node_type    = "cache.t3.medium"
