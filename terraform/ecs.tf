
resource "aws_ecs_cluster" "cluster" {
  name = "enterprise-cluster"
}

resource "aws_iam_role" "ecs_exec" {
  name = "ecsExecRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "ecs-tasks.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_ecs_task_definition" "task" {
  family = "enterprise-task"
  requires_compatibilities = ["FARGATE"]
  cpu = "256"
  memory = "512"
  network_mode = "awsvpc"

  execution_role_arn = aws_iam_role.ecs_exec.arn

  container_definitions = jsonencode([{
    name = "app"
    image = "${aws_ecr_repository.repo.repository_url}:latest"
    portMappings = [{
      containerPort = 80
    }]
  }])
}

resource "aws_ecs_service" "service" {
  name = "enterprise-service"
  cluster = aws_ecs_cluster.cluster.id
  task_definition = aws_ecs_task_definition.task.arn
  desired_count = 2
  launch_type = "FARGATE"

  network_configuration {
    subnets = [aws_subnet.private.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.tg.arn
    container_name = "app"
    container_port = 80
  }
}
