# alb.tf
# --------------------------------------------------------------------
# WHAT: Application Load Balancer, its target group + health check,
#       the listener, and the attachments of the web instances.
# WHY : The ALB is the single public front door. It spreads incoming
#       HTTP traffic across the web instances in both AZs and only sends
#       traffic to instances that pass the health check — this is what
#       delivers the "highly available" behaviour.
# --------------------------------------------------------------------

# The load balancer itself. "internet-facing" = gets a public DNS name.
resource "aws_lb" "app" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id # must span the public subnets/AZs.

  tags = { Name = "${var.project_name}-alb" }
}

# A target group is the pool of web servers the ALB forwards to.
resource "aws_lb_target_group" "web" {
  name     = "${var.project_name}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  # Health check: the ALB requests "/" every 30s.
  # 2 consecutive good responses = healthy, 2 bad = unhealthy.
  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200" # expect an HTTP 200 OK.
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = { Name = "${var.project_name}-tg" }
}

# Register each web instance into the target group.
resource "aws_lb_target_group_attachment" "web" {
  count            = var.web_instance_count
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web[count.index].id
  port             = 80
}

# The listener: accept HTTP on port 80 and forward to the target group.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
