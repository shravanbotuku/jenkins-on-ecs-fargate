resource "aws_ecs_task_definition" "controller" {
  family                   = "${var.name}-controller"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 1024 # 1 vCPU
  memory                   = 2048 # 2 GB
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.controller.arn

  volume {
    name = "jenkins-home"

    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.jenkins_home.id
      transit_encryption = "ENABLED"

      authorization_config {
        access_point_id = aws_efs_access_point.jenkins_home.id
        iam             = "ENABLED"
      }
    }
  }

  container_definitions = jsonencode([{
    name      = "jenkins"
    image     = "${module.ecr.repository_urls["jenkins-controller"]}:${var.image_tag}"
    essential = true

    portMappings = [
      { containerPort = 8080 },  # web
      { containerPort = 50000 }, # agents
    ]

    mountPoints = [{
      sourceVolume  = "jenkins-home"
      containerPath = "/var/jenkins_home"
    }]

    # These values fill the ${...} placeholders in the Jenkins configuration (JCasC).
    environment = [
      { name = "ENVIRONMENT", value = var.environment },
      { name = "JENKINS_URL", value = "https://${var.jenkins_hostname}/" },
      { name = "AWS_REGION", value = var.region },
      { name = "ECS_CLUSTER_ARN", value = aws_ecs_cluster.cluster.arn },
      { name = "AGENT_IMAGE", value = "${module.ecr.repository_urls["jenkins-agent"]}:${var.image_tag}" },
      { name = "AGENT_TUNNEL", value = "controller.${aws_service_discovery_private_dns_namespace.jenkins.name}:50000" },
      { name = "AGENT_SUBNETS", value = join(",", module.network.private_subnet_ids) },
      { name = "AGENT_SECURITY_GROUP", value = aws_security_group.agent.id },
      { name = "AGENT_EXECUTION_ROLE_ARN", value = aws_iam_role.execution.arn },
      { name = "AGENT_ROLE_ARN", value = aws_iam_role.agent.arn },
      { name = "AGENT_CAPACITY_PROVIDER", value = var.agent_capacity_provider },
      { name = "DEPLOY_ROLE_ARN", value = aws_iam_role.deploy.arn },
      { name = "AGENT_LOG_GROUP", value = aws_cloudwatch_log_group.agents.name },
    ]

    # The password of the emergency admin account. ECS reads it from Secrets
    # Manager when the task starts. Create it by hand before starting Jenkins (see the README).
    secrets = [{
      name      = "BREAK_GLASS_PASSWORD"
      valueFrom = "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:/jenkins/controller/break-glass-password"
    }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.controller.name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "controller"
      }
    }
  }])
}

resource "aws_ecs_service" "controller" {
  name            = "controller"
  cluster         = aws_ecs_cluster.cluster.id
  task_definition = aws_ecs_task_definition.controller.arn
  desired_count   = var.controller_desired_count

  capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }

  # Only one task may write to JENKINS_HOME. An update stops the old task
  # first and then starts the new one, so there is a short gap.
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100

  # Jenkins takes a few minutes to start. Do not mark it unhealthy too early.
  health_check_grace_period_seconds = 300

  network_configuration {
    subnets          = module.network.private_subnet_ids
    security_groups  = [aws_security_group.controller.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.controller.arn
    container_name   = "jenkins"
    container_port   = 8080
  }

  service_registries {
    registry_arn = aws_service_discovery_service.controller.arn
  }

  depends_on = [
    aws_ecs_cluster_capacity_providers.capacity,
    aws_lb_listener.https,
    aws_efs_mount_target.jenkins_home,
  ]
}
