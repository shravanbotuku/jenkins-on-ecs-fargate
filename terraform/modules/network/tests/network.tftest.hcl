# Tests for the network module. They plan against a fake AWS provider,
# so they need no AWS account. Run them with:
#   terraform init -backend=false
#   terraform test

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  # The IAM role needs a valid policy document.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name                 = "test"
  vpc_cidr             = "10.20.0.0/16"
  single_nat_gateway   = true
  flow_log_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/test"
}

run "one_nat_gateway" {
  command = plan

  assert {
    condition     = aws_subnet.public[*].cidr_block == ["10.20.0.0/24", "10.20.1.0/24"]
    error_message = "The public subnets should be 10.20.0.0/24 and 10.20.1.0/24."
  }

  assert {
    condition     = aws_subnet.private[*].cidr_block == ["10.20.16.0/22", "10.20.20.0/22"]
    error_message = "The private subnets should be 10.20.16.0/22 and 10.20.20.0/22."
  }

  assert {
    condition     = length(aws_nat_gateway.nat) == 1 && length(aws_route_table.private) == 1
    error_message = "One NAT gateway should come with one private route table."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Public subnets must not hand out public IPs automatically."
  }
}

run "one_nat_gateway_per_zone" {
  command = plan

  variables {
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.nat) == 2 && length(aws_route_table.private) == 2
    error_message = "Two zones should get two NAT gateways and two private route tables."
  }
}

run "rejects_a_vpc_range_that_is_not_a_slash_16" {
  command = plan

  variables {
    vpc_cidr = "10.20.0.0/20"
  }

  expect_failures = [var.vpc_cidr]
}
