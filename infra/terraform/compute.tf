data "aws_ssm_parameter" "al2023_arm64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "${var.project_name}-app"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

data "aws_iam_policy_document" "ssm" {
  statement {
    actions = [
      "ssm:UpdateInstanceInformation",
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "ssm" {
  name   = "session-manager"
  role   = aws_iam_role.app.name
  policy = data.aws_iam_policy_document.ssm.json
}

resource "aws_iam_instance_profile" "app" {
  name = "${var.project_name}-app"
  role = aws_iam_role.app.name
}

data "aws_ec2_instance_type_offerings" "app" {
  location_type = "availability-zone"
  filter {
    name   = "location"
    values = [aws_subnet.app.availability_zone]
  }
  filter {
    name   = "instance-type"
    values = [var.instance_type]
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.al2023_arm64.value
  instance_type               = var.instance_type
  iam_instance_profile        = aws_iam_instance_profile.app.name
  subnet_id                   = aws_subnet.app.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.origin.id]
  depends_on = [
    aws_route_table_association.app,
    aws_route.ipv6,
    aws_iam_role_policy.ssm,
    aws_iam_role_policy.backups,
  ]
  user_data = templatefile("${path.module}/user-data.sh.tftpl", {
    host_env   = local.host_env
    aws_region = var.aws_region
  })

  metadata_options {
    http_tokens                 = "required"
    http_protocol_ipv6          = "enabled"
    http_put_response_hop_limit = 1
  }

  dynamic "credit_specification" {
    for_each = startswith(var.instance_type, "t4g.") ? [true] : []
    content {
      cpu_credits = "unlimited"
    }
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.root_volume_gb
    encrypted   = true
  }

  tags = { Name = "${var.project_name}-app" }

  lifecycle {
    # A new AMI release must not replace the running instance on the next apply.
    ignore_changes = [ami, user_data]
    precondition {
      condition     = contains(data.aws_ec2_instance_type_offerings.app.instance_types, var.instance_type)
      error_message = "The selected instance type is unavailable in this Availability Zone."
    }
  }
}

resource "aws_ebs_volume" "sqlite" {
  availability_zone = aws_subnet.app.availability_zone
  size              = var.data_volume_gb
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "${var.project_name}-sqlite" }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_volume_attachment" "sqlite" {
  stop_instance_before_detaching = true
  device_name                    = "/dev/sdf"
  volume_id                      = aws_ebs_volume.sqlite.id
  instance_id                    = aws_instance.app.id
}
