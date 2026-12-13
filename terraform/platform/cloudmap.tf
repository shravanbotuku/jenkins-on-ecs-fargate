# A private DNS name for the controller, so agents can find it without a load balancer.
# Agents connect to controller.<name>.local:50000.
resource "aws_service_discovery_private_dns_namespace" "jenkins" {
  name = "${var.name}.local"
  vpc  = module.network.vpc_id
}

resource "aws_service_discovery_service" "controller" {
  name = "controller"

  dns_config {
    namespace_id   = aws_service_discovery_private_dns_namespace.jenkins.id
    routing_policy = "MULTIVALUE"

    dns_records {
      type = "A"
      ttl  = 10
    }
  }
}
