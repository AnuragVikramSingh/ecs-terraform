# AWS Secrets Manager Secret for API secrets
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
