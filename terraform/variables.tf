variable "aws_region" {
  description = "AWS Region Name"
  type        = string
}

variable "aws_vpc" {
  description = "AWS VPC will be used for the Project"
  type        = string
}

variable "ami_img" {
    description = "AMI Image for Jenkins Server"
    type = string
}
