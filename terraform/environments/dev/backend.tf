terraform {
  backend "s3" {
    bucket       = "metabase-ha-tfstate-545572979105-us-east-1"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}