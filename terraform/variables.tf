variable "resource_group" {
  description = "Contract value 'resource_group'."
  type        = string
  default     = "rg-tikner-test"
}

variable "location" {
  description = "Contract value 'location'."
  type        = string
  default     = "francecentral"
}

variable "vnet_address_space" {
  description = "Contract value 'vnet_address_space'."
  type        = string
  default     = "10.0.0.0/16"
}

variable "storage_account_name" {
  description = "Contract value 'storage_account_name'."
  type        = string
  default     = "sttiknertest01"
}

variable "account_tier" {
  description = "Contract value 'account_tier'."
  type        = string
  default     = "Standard"
}

variable "account_replication_type" {
  description = "Contract value 'account_replication_type'."
  type        = string
  default     = "LRS"
}

variable "min_tls_version" {
  description = "Contract value 'min_tls_version'."
  type        = string
  default     = "TLS1_2"
}
