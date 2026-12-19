mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "000000000000"
    }
  }
  mock_data "aws_region" {
    defaults = {
      id = "us-east-1"
    }
  }
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}
mock_provider "awscc" {}
mock_provider "random" {}
mock_provider "time" {}
mock_provider "null" {}
mock_provider "archive" {}
mock_provider "local" {}

run "plan_new_external_runtime_roles" {
  command = plan

  module {
    source = "./tests/fixtures/runtime-external-roles"
  }

  providers = {
    aws     = aws
    awscc   = awscc
    random  = random
    time    = time
    null    = null
    archive = archive
    local   = local
  }

  assert {
    condition     = toset(keys(module.agentcore.runtime_role_arns)) == toset(["managed_code", "managed_container"])
    error_message = "Only module-managed runtimes without a supplied role should create IAM roles."
  }
}
