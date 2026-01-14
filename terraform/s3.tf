# Add this at the top of your s3.tf
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "random_id" "logs_suffix" {
  byte_length = 4
}

# 2. S3 Bucket for application assets
resource "aws_s3_bucket" "nodejs_app_bucket" {
  bucket = "nodejs-mysql-app-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "Node.js App Bucket"
    Project     = "nodejs-mysql"
    Environment = "dev"
  }
}

# 3. Security & Versioning Configurations
resource "aws_s3_bucket_versioning" "nodejs_bucket_versioning" {
  bucket = aws_s3_bucket.nodejs_app_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "nodejs_bucket_encryption" {
  bucket = aws_s3_bucket.nodejs_app_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "nodejs_bucket_public_access" {
  bucket = aws_s3_bucket.nodejs_app_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 4. Data source for Account ID
data "aws_caller_identity" "current" {}

# 5. Simple bucket policy (optional - remove if not needed)
# Temporarily disabled - set count = 1 to enable
resource "aws_s3_bucket_policy" "nodejs_bucket_policy" {
  count = 0  # Set to 1 to enable when ready
  
  bucket = aws_s3_bucket.nodejs_app_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCurrentUserAccess"
        Effect    = "Allow"
        Principal = {
          AWS = data.aws_caller_identity.current.arn
        }
        Action = [
          "s3:*"
        ]
        Resource = [
          aws_s3_bucket.nodejs_app_bucket.arn,
          "${aws_s3_bucket.nodejs_app_bucket.arn}/*"
        ]
      }
    ]
  })
}

# 6. Logging Bucket
resource "aws_s3_bucket" "app_logs_bucket" {
  bucket = "nodejs-mysql-logs-${random_id.logs_suffix.hex}"
}

resource "aws_s3_bucket_lifecycle_configuration" "logs_lifecycle" {
  bucket = aws_s3_bucket.app_logs_bucket.id
  rule {
    id     = "auto-delete-old-logs"
    status = "Enabled"
    expiration {
      days = 1  # Changed from 90 to 1 day for testing
    }
  }
}

# 7. File upload locals
locals {
  image_files = fileset("${path.module}/../public/images", "**")
}


locals {
  mime_types = {
    jpg  = "image/jpeg"
    jpeg = "image/jpeg"
    png  = "image/png"
    gif  = "image/gif"
    svg  = "image/svg+xml"
    webp = "image/webp"
    ico  = "image/x-icon"
    bmp  = "image/bmp"
    tiff = "image/tiff"
  }
}

resource "aws_s3_object" "nodejs_app_objects" {

  for_each = local.image_files
  bucket   = aws_s3_bucket.nodejs_app_bucket.id
  key      = "images/${each.value}"
  source   = "${path.module}/../public/images/${each.value}"


  # Auto-detect MIME type based on file extension
  content_type = lookup(
    local.mime_types,
    lower(regex("\\.([^.]+)$", each.value)[0]),
    "application/octet-stream"
  )

  etag = filemd5("${path.module}/../public/images/${each.value}")

}


