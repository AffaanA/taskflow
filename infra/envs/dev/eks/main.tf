# ---------------- Look up the always-on network and database ----------------
data "aws_vpc" "this" {
  tags = { Name = "taskflow-dev" }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.this.id]
  }
  tags = { "kubernetes.io/role/internal-elb" = "1" }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.this.id]
  }
  tags = { "kubernetes.io/role/elb" = "1" }
}

data "aws_route_table" "private" {
  vpc_id = data.aws_vpc.this.id
  tags   = { Name = "taskflow-dev-private" }
}

data "aws_security_group" "db" {
  vpc_id = data.aws_vpc.this.id
  name   = "taskflow-dev-db"
}

data "aws_iam_role" "tf_apply" {
  name = "taskflow-tf-apply" # the pipeline will deploy to the cluster later
}

# ---------------- NAT: only exists while the cluster does ----------------
# Nodes sit in private subnets and need outbound internet to pull images.
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "taskflow-dev-nat" }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = sort(data.aws_subnets.public.ids)[0]
  tags          = { Name = "taskflow-dev-nat" }
}

resource "aws_route" "private_nat" {
  route_table_id         = data.aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this.id
}

# ---------------- The cluster ----------------
module "eks" {
  source = "../../../modules/eks"

  name                   = "taskflow-dev"
  kubernetes_version     = var.kubernetes_version
  subnet_ids             = data.aws_subnets.private.ids
  public_access_cidrs    = var.public_access_cidrs
  endpoint_public_access = true # dev only, see ADR 0003

  admin_principal_arns = [
    var.sso_admin_role_arn,
    data.aws_iam_role.tf_apply.arn,
  ]

  # Spot is ~60-70% cheaper; two types make it more likely capacity is available
  node_capacity_type  = "SPOT"
  node_instance_types = ["t3.medium", "t3a.medium"]

  depends_on = [aws_route.private_nat] # nodes can't join without outbound internet
}

# ---------------- Let the cluster reach the database ----------------
# Lives here, so it disappears with the cluster: the DB is only open while EKS exists.
resource "aws_vpc_security_group_ingress_rule" "db_from_eks" {
  security_group_id            = data.aws_security_group.db.id
  referenced_security_group_id = module.eks.cluster_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL from EKS"
}
