# AWS provider configuration for ap-southeast-2 (Sydney)
# Authentication via pre-configured workspace variable sets (dynamic credentials)
provider "aws" {
  region = "ap-southeast-2"

  default_tags {
    tags = local.common_tags
  }
}
