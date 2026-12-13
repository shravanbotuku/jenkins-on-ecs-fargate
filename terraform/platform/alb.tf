# Certificate for the Jenkins hostname. The DNS zone is on Cloudflare, so the
# validation record is added there by hand (see the README). ACM gives the same
# record for the same hostname every time, so it is added only once.
resource "aws_acm_certificate" "jenkins" {
  domain_name       = var.jenkins_hostname
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# Waits until the validation record exists in Cloudflare.
resource "aws_acm_certificate_validation" "jenkins" {
  certificate_arn = aws_acm_certificate.jenkins.arn

  timeouts {
    create = "30m"
  }
}

resource "aws_lb" "jenkins" {
  #checkov:skip=CKV_AWS_91:Access logs need an extra bucket. Left out to keep this simple.
  #checkov:skip=CKV_AWS_150:Deletion protection would block the daily destroy.
  #checkov:skip=CKV2_AWS_28:A WAF costs extra and is not needed for this project.
  name                       = var.name
  load_balancer_type         = "application"
  subnets                    = module.network.public_subnet_ids
  security_groups            = [aws_security_group.alb.id]
  drop_invalid_header_fields = true
}

resource "aws_lb_target_group" "controller" {
  name        = "${var.name}-controller"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip" # Fargate tasks are registered by IP address
  vpc_id      = module.network.vpc_id

  # The load balancer stops sending traffic to a task that does not answer on /login.
  health_check {
    path    = "/login"
    matcher = "200"
  }

  deregistration_delay = 30
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.jenkins.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate_validation.jenkins.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.controller.arn
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.jenkins.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}
