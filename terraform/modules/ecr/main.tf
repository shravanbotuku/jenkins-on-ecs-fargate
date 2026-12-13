# Every repository gets the same rules.
resource "aws_ecr_repository" "repository" {
  for_each = toset(var.repositories)

  name = "${var.name_prefix}/${each.key}"

  # A tag such as "v1.2.0" can never be overwritten with a different image.
  image_tag_mutability = "IMMUTABLE"

  force_delete = var.force_delete

  # Scans every pushed image for known vulnerabilities.
  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = var.kms_key_arn
  }
}

# Storage is billed per GB, so old images are deleted automatically.
resource "aws_ecr_lifecycle_policy" "lifecycle" {
  for_each = aws_ecr_repository.repository

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Delete untagged images after 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep the newest 30 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 30
        }
        action = { type = "expire" }
      },
    ]
  })
}
