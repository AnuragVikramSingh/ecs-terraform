# AWS Secrets Manager Secret for API secrets
#
# This resource creates a managed secret within the module. It can be used to store
# application secrets directly (e.g., via the AWS console or CLI after deployment).
# The ARN of this secret is included in the execution role's IAM policy.
#
# For referencing pre-existing external secrets, use the var.secrets map variable
# which accepts a map of environment variable names to existing secret ARNs.
# Those ARNs are also granted access in the execution role's IAM policy.
resource "aws_secretsmanager_secret" "api_secrets" {
  name        = "${var.project_name}/${var.environment}/api-secrets"
  description = "Secrets for the ${var.project_name} API in ${var.environment}"

  tags = {
    Name = "${var.project_name}-${var.environment}-api-secrets"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_secretsmanager_secret_version" "api_secrets" {
  secret_id = aws_secretsmanager_secret.api_secrets.id
  secret_string = jsonencode({
    placeholder = "Replace with actual secret values"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}
