data "aws_caller_identity" "current" {}

# --------------------------------------------------
# KMS KEY FOR TERRAFORM STATE ENCRYPTION
# --------------------------------------------------

resource "aws_kms_key" "terraform_state" {
  description             = "KMS key for App_Deployment Terraform state"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "EnableAccountRootPermissions"
        Effect = "Allow"

        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }

        Action   = "kms:*"
        Resource = "*"
      }
    ]
  })
}

resource "aws_kms_alias" "terraform_state" {
  name          = "alias/app-deployment-terraform-state"
  target_key_id = aws_kms_key.terraform_state.key_id
}

# --------------------------------------------------
# TERRAFORM STATE BUCKET
# --------------------------------------------------

resource "aws_s3_bucket" "terraform_state" {
  bucket        = "app-deployment-tfstate-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
  force_destroy = false

  #checkov:skip=CKV2_AWS_62:Event notifications are not required for Terraform state storage in this POC.
  #checkov:skip=CKV_AWS_144:Cross-region replication deferred for this single-region POC.
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.terraform_state.arn
    }

    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# --------------------------------------------------
# ACCESS LOGGING BUCKET
# --------------------------------------------------

resource "aws_s3_bucket" "terraform_logs" {
  # This bucket is the destination for S3 server access logs
  # from the Terraform state bucket.
  # Logging is intentionally not enabled on this destination
  # to avoid recursive access-log generation.

  bucket        = "app-deployment-tfstate-logs-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
  force_destroy = false
}
resource "aws_s3_bucket_public_access_block" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }

  #checkov:skip=CKV2_AWS_65:ACLs are required for S3 server access log delivery using the log-delivery-write ACL.
}

resource "aws_s3_bucket_acl" "terraform_logs" {
  depends_on = [
    aws_s3_bucket_ownership_controls.terraform_logs,
    aws_s3_bucket_public_access_block.terraform_logs
  ]

  bucket = aws_s3_bucket.terraform_logs.id
  acl    = "log-delivery-write"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --------------------------------------------------
# ENABLE ACCESS LOGGING ON STATE BUCKET
# --------------------------------------------------

resource "aws_s3_bucket_logging" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  target_bucket = aws_s3_bucket.terraform_logs.id
  target_prefix = "terraform-state-access-logs/"
}

# --------------------------------------------------
# LIFECYCLE CONFIGURATION
# --------------------------------------------------

resource "aws_s3_bucket_lifecycle_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    id     = "retain-noncurrent-state-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  rule {
    id     = "expire-access-logs"
    status = "Enabled"

    filter {}

    expiration {
      days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# --------------------------------------------------
# BUCKET POLICIES
# --------------------------------------------------

resource "aws_s3_bucket_policy" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"

        Resource = [
          aws_s3_bucket.terraform_state.arn,
          "${aws_s3_bucket.terraform_state.arn}/*"
        ]

        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

resource "aws_s3_bucket_policy" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowS3ServerAccessLogging"
        Effect = "Allow"
        Principal = {
          Service = "logging.s3.amazonaws.com"
        }

        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.terraform_logs.arn}/*"

        Condition = {
          ArnLike = {
            "aws:SourceArn" = aws_s3_bucket.terraform_state.arn
          }

          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      },
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"

        Resource = [
          aws_s3_bucket.terraform_logs.arn,
          "${aws_s3_bucket.terraform_logs.arn}/*"
        ]

        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}
resource "aws_s3_bucket_versioning" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}
data "aws_iam_policy_document" "terraform_logs" {
  statement {
    sid    = "S3ServerAccessLogsPolicy"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["logging.s3.amazonaws.com"]
    }

    actions = ["s3:PutObject"]

    resources = [
      "${aws_s3_bucket.terraform_logs.arn}/terraform-state-access-logs/*"
    ]

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [aws_s3_bucket.terraform_state.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_s3_bucket_policy" "terraform_logs" {
  bucket = aws_s3_bucket.terraform_logs.id
  policy = data.aws_iam_policy_document.terraform_logs.json
}
