mock_provider "aws" {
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

run "user_managed_code_version" {
  command = apply

  variables {
    runtimes = {
      pinned = {
        source_type        = "CODE"
        code_s3_bucket     = "test-agent-artifacts"
        code_s3_key        = "releases/agent.zip"
        code_s3_version_id = "test-version-id"
        code_entry_point   = ["agent.py"]
        execution_role_arn = format("arn:aws:iam::%012d:role/mock-runtime", 0)
        create_endpoint    = false
      }
      latest = {
        source_type        = "CODE"
        code_s3_bucket     = "test-agent-artifacts"
        code_s3_key        = "releases/latest.zip"
        code_entry_point   = ["agent.py"]
        execution_role_arn = format("arn:aws:iam::%012d:role/mock-runtime", 0)
        create_endpoint    = false
      }
    }
  }

  assert {
    condition     = awscc_bedrockagentcore_runtime.runtime_code["pinned"].agent_runtime_artifact.code_configuration.code.s3.version_id == "test-version-id"
    error_message = "The runtime artifact must use the supplied S3 object version ID."
  }

  assert {
    condition     = awscc_bedrockagentcore_runtime.runtime_code["pinned"].agent_runtime_artifact.code_configuration.code.s3.bucket == "test-agent-artifacts" && awscc_bedrockagentcore_runtime.runtime_code["pinned"].agent_runtime_artifact.code_configuration.code.s3.prefix == "releases/agent.zip"
    error_message = "The runtime artifact must retain the caller's bucket and object key."
  }

  assert {
    condition     = awscc_bedrockagentcore_runtime.runtime_code["latest"].agent_runtime_artifact.code_configuration.code.s3.bucket == "test-agent-artifacts" && awscc_bedrockagentcore_runtime.runtime_code["latest"].agent_runtime_artifact.code_configuration.code.s3.prefix == "releases/latest.zip"
    error_message = "A user-managed runtime must also work without a pinned S3 version."
  }
}

run "plan_module_managed_code" {
  command = plan

  variables {
    runtimes = {
      managed = {
        source_type      = "CODE"
        code_source_path = "./examples/basic-code-runtime/src"
        code_entry_point = ["agent.py"]
        create_endpoint  = false
      }
    }
  }

  assert {
    condition     = awscc_bedrockagentcore_runtime.runtime_code["managed"].agent_runtime_artifact.code_configuration.code.s3.prefix == "source.zip"
    error_message = "Module-managed deployments must keep using their built source.zip artifact."
  }
}
