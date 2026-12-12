mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-west-2a"] }
  }
  mock_data "aws_ec2_instance_type_offerings" {
    defaults = { instance_types = ["t4g.micro"] }
  }
  mock_resource "aws_vpc" {
    defaults = { ipv6_cidr_block = "2001:db8:1::/56" }
  }
}
mock_provider "cloudflare" {
  mock_data "cloudflare_zone" {
    defaults = {
      account = { id = "12345678901234567890123456789012" }
      name    = "example.org"
      paused  = false
      status  = "active"
    }
  }
}

variables {
  aws_account_id        = "123456789012"
  cloudflare_account_id = "12345678901234567890123456789012"
  cloudflare_zone_id    = "01234567890123456789012345678901"
  hostname              = "nba.example.org"
}

run "origin" {
  command = plan
  assert {
    condition     = aws_volume_attachment.sqlite.stop_instance_before_detaching && length(aws_vpc_security_group_egress_rule.tunnel) == 40
    error_message = "Unsafe attachment or tunnel rules."
  }
}

run "invalid_inputs" {
  command = plan
  variables {
    project_name   = "aws-test"
    alert_email    = ""
    instance_type  = "t4g."
    root_volume_gb = 7
    data_volume_gb = 2.5
  }
  expect_failures = [var.project_name, var.alert_email, var.instance_type, var.root_volume_gb, var.data_volume_gb]
}

run "reserved_prefix" {
  command = plan
  variables {
    project_name = "ssm-test"
  }
  expect_failures = [var.project_name]
}

run "different_account" {
  command = plan
  override_data {
    target = data.cloudflare_zone.app
    values = {
      account = { id = "00000000000000000000000000000000" }
      name    = "example.org"
      paused  = false
      status  = "active"
    }
  }
  expect_failures = [data.cloudflare_zone.app]
}

run "pending" {
  command = plan
  override_data {
    target = data.cloudflare_zone.app
    values = {
      account = { id = "12345678901234567890123456789012" }
      name    = "example.org"
      paused  = false
      status  = "pending"
    }
  }
  expect_failures = [data.cloudflare_zone.app]
}

run "paused" {
  command = plan
  override_data {
    target = data.cloudflare_zone.app
    values = {
      account = { id = "12345678901234567890123456789012" }
      name    = "example.org"
      paused  = true
      status  = "active"
    }
  }
  expect_failures = [data.cloudflare_zone.app]
}
