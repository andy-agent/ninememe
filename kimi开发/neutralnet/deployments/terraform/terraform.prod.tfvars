# Production Environment Variables
# 生产环境变量配置

environment = "prod"
aws_region  = "us-east-1"

vpc_cidr           = "10.0.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
public_subnet_cidrs  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]

node_group_desired_size = 5
node_group_min_size     = 3
node_group_max_size     = 20
node_instance_types     = ["m6i.2xlarge", "m6i.4xlarge"]

db_instance_class  = "db.r6g.xlarge"
redis_node_type    = "cache.r6g.large"
