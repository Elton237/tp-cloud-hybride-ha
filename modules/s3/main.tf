resource "aws_s3_bucket" "pritunl_backups" {
  bucket = "pritunl-config-backup-${random_string.suffix.result}" # Nom unique
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.pritunl_backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

output "bucket_name" {
  value = aws_s3_bucket.pritunl_backups.id
}