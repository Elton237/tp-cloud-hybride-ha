# Rôle IAM pour Lambda
resource "aws_iam_role" "lambda_role" {
  name = "pritunl_lambda_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Archive du code Lambda
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_content = "def lambda_handler(event, context): return 'Check Completed'"
  source_content_filename = "index.py"
  output_path = "${path.module}/lambda.zip"
}

# La fonction Lambda
resource "aws_lambda_function" "pritunl_manager" {
  filename      = data.archive_file.lambda_zip.output_path
  function_name = "PritunlHealthCheck"
  role          = aws_iam_role.lambda_role.arn
  handler       = "index.lambda_handler"
  runtime       = "python3.9"
}