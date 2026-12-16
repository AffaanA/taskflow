# Find the network by its tags instead of reading the network stack's state file.
# The stacks stay independent: this one only needs the VPC to exist, not access to its state.
data "aws_vpc" "this" {
  tags = { Name = "taskflow-dev" }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.this.id]
  }

  tags = { "kubernetes.io/role/internal-elb" = "1" } # the tag our module puts on private subnets
}

module "postgres" {
  source = "../../../modules/postgres"

  name       = "taskflow-dev"
  vpc_id     = data.aws_vpc.this.id
  subnet_ids = data.aws_subnets.private.ids

  # Temporary: anything inside the VPC. Narrowed to the EKS nodes' security group in the next step.
  allowed_cidr_blocks = [data.aws_vpc.this.cidr_block]

  # Dev is throwaway: allow a clean destroy
  deletion_protection = false
  skip_final_snapshot = true
}
