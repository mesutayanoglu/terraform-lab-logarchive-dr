variable "primary_region" {
    type    = string
    default = "westeurope"
}

variable "secondary_region" {
    type    = string
    default = "northeurope"
}

variable "environment" {
  type = string
  default = "prd"
}

variable "workload" {
  type = string
  default = "logarchive"
}

variable "tags" {
  type = map(string)
  default = {
    "project" = "terraform-lab-logarchive-dr",
    "environment" = "production",
    "managed_by" = "terraform"
  }
}