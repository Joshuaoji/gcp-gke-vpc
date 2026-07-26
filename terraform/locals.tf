locals {
  name_prefix = "${var.environment}-internal"

  common_labels = {
    environment = var.environment
    managed_by  = "terraform"
    architecture = "internal-3tier"
  }

  internal_source_ranges = concat(
    [var.vpc_cidr],
    var.corporate_cidr_ranges,
  )
}
