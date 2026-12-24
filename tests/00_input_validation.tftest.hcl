mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = format("%012d", 0)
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

run "reject_browser_recording_without_config" {
  command = plan

  variables {
    browsers = {
      recording-browser = { recording_enabled = true }
    }
  }

  expect_failures = [var.browsers]
}

run "reject_lambda_target_without_config" {
  command = plan

  variables {
    gateways = { example-gateway = {} }

    gateway_targets = {
      lambda-tool = {
        gateway_name = "example-gateway"
        type         = "LAMBDA"
      }
    }
  }

  expect_failures = [var.gateway_targets]
}

run "plan_valid_browser_and_gateway_targets" {
  command = plan

  variables {
    browsers = {
      default-browser = {}
      recording-browser = {
        recording_enabled = true
        recording_config = {
          bucket = "example-browser-recordings"
          prefix = "recordings/"
        }
      }
    }

    gateways = { example-gateway = {} }

    gateway_targets = {
      lambda-tool = {
        gateway_name = "example-gateway"
        type         = "LAMBDA"
        lambda_config = {
          lambda_arn       = format("arn:aws:lambda:us-east-1:%012d:function:example", 0)
          tool_schema_type = "S3"
          s3_schema        = { uri = "s3://example-agentcore-artifacts/tool.json" }
        }
      }
      mcp-tool = {
        gateway_name      = "example-gateway"
        type              = "MCP_SERVER"
        mcp_server_config = { endpoint = "https://example.com/mcp" }
      }
    }
  }

  assert {
    condition     = awscc_bedrockagentcore_browser_custom.browser["recording-browser"].recording_config.s3_location.bucket == "example-browser-recordings"
    error_message = "An enabled browser should use the configured recording bucket."
  }

  assert {
    condition     = toset(keys(aws_bedrockagentcore_gateway_target.gateway_target)) == toset(["lambda-tool", "mcp-tool"])
    error_message = "Both valid Lambda and MCP server targets should plan."
  }
}
