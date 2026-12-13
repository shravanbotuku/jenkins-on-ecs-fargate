# Who can talk to whom:
#   internet -> load balancer (443, 80) -> controller (8080)
#   agents -> controller (50000)
#   controller -> EFS (2049)

resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  description = "Load balancer"
  vpc_id      = module.network.vpc_id

  tags = { Name = "${var.name}-alb" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "controller" {
  name_prefix = "${var.name}-controller-"
  description = "Jenkins controller"
  vpc_id      = module.network.vpc_id

  tags = { Name = "${var.name}-controller" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "agent" {
  name_prefix = "${var.name}-agent-"
  description = "Jenkins build agents"
  vpc_id      = module.network.vpc_id

  tags = { Name = "${var.name}-agent" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "efs" {
  name_prefix = "${var.name}-efs-"
  description = "EFS file system"
  vpc_id      = module.network.vpc_id

  tags = { Name = "${var.name}-efs" }

  lifecycle {
    create_before_destroy = true
  }
}

# Load balancer

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from the internet"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from the internet, redirected to HTTPS"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "alb_to_controller" {
  security_group_id            = aws_security_group.alb.id
  description                  = "To the Jenkins controller"
  referenced_security_group_id = aws_security_group.controller.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

# Controller

resource "aws_vpc_security_group_ingress_rule" "controller_from_alb" {
  security_group_id            = aws_security_group.controller.id
  description                  = "Web traffic from the load balancer"
  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

resource "aws_vpc_security_group_ingress_rule" "controller_from_agents" {
  security_group_id            = aws_security_group.controller.id
  description                  = "Agents connect to the controller"
  referenced_security_group_id = aws_security_group.agent.id
  ip_protocol                  = "tcp"
  from_port                    = 50000
  to_port                      = 50000
}

# The controller needs the internet for plugins and for the ECS API (through the NAT gateway).
resource "aws_vpc_security_group_egress_rule" "controller_out" {
  security_group_id = aws_security_group.controller.id
  description       = "All outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Agents

# Agents need the internet to clone code and pull dependencies.
resource "aws_vpc_security_group_egress_rule" "agent_out" {
  security_group_id = aws_security_group.agent.id
  description       = "All outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# EFS

resource "aws_vpc_security_group_ingress_rule" "efs_from_controller" {
  security_group_id            = aws_security_group.efs.id
  description                  = "NFS from the Jenkins controller"
  referenced_security_group_id = aws_security_group.controller.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
}
