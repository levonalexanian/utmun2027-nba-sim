mock_provider "aws" {}

variables {
  aws_account_id = "123456789012"
  bucket         = "nba-test-state"
  region         = "us-west-2"
  state_key      = "nba/prod.tfstate"
}

run "protected_state" {
  command = plan
  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.state.block_public_acls,
      aws_s3_bucket_public_access_block.state.ignore_public_acls,
      aws_s3_bucket_public_access_block.state.block_public_policy,
      aws_s3_bucket_public_access_block.state.restrict_public_buckets,
      aws_s3_bucket_versioning.state.versioning_configuration[0].status == "Enabled",
      one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "AES256",
      aws_s3_bucket_lifecycle_configuration.locks.rule[0].filter[0].prefix == "nba/prod.tfstate.tflock",
    ])
    error_message = "State storage protections changed."
  }
}

run "empty_config" {
  command = plan
  variables {
    aws_account_id = ""
    bucket         = " "
    region         = ""
    state_key      = ""
  }
  expect_failures = [var.aws_account_id, var.region, var.bucket, var.state_key]
}
