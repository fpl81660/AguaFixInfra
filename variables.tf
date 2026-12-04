variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "ssh_public_key" {
  type = string
  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa) [A-Za-z0-9+/=]+( [^\r\n]*)?$", var.ssh_public_key))
    error_message = "Indica el contenido de una clave SSH p�blica."
  }
}

variable "docker_user" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9_-]{1,29}$", var.docker_user))
    error_message = "Usa el nombre de usuario o espacio de Docker Hub."
  }
}

variable "bucket_name" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Usa un nombre de bucket �nico con min�sculas, n�meros y guiones."
  }
}

variable "noip_hostname" {
  type      = string
  sensitive = true
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*(\\.[a-z0-9][a-z0-9-]*)+$", var.noip_hostname))
    error_message = "Indica el hostname de No-IP sin protocolo ni ruta."
  }
}

variable "noip_username" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "noip_password" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "noip_user_agent" {
  type = string
}

variable "db_user" {
  type    = string
  default = "aguafix"
  validation {
    condition     = can(regex("^[a-z_][a-z0-9_]{0,62}$", var.db_user))
    error_message = "Usa un usuario PostgreSQL v�lido."
  }
}

variable "db_name" {
  type    = string
  default = "aguafix"
  validation {
    condition     = can(regex("^[a-z_][a-z0-9_]{0,62}$", var.db_name))
    error_message = "Usa un nombre de base PostgreSQL v�lido."
  }
}

variable "db_password" {
  type      = string
  sensitive = true
  ephemeral = true
  validation {
    condition     = length(var.db_password) >= 24 && !can(regex("[\r\n]", var.db_password))
    error_message = "Usa una contrase�a de base de datos de al menos 24 caracteres y una sola l�nea."
  }
}

variable "mailer_service" {
  type    = string
  default = "gmail"
}

variable "mailer_user" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "mailer_token" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "reports_notification_email" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "session_secret" {
  type      = string
  sensitive = true
  ephemeral = true
  validation {
    condition     = length(var.session_secret) >= 32 && !can(regex("[\r\n]", var.session_secret))
    error_message = "Indica un secreto para sesiones de al menos 32 caracteres y una sola l�nea."
  }
}

variable "municipal_user_ids" {
  type    = list(string)
  default = []
  validation {
    condition = alltrue([
      for id in var.municipal_user_ids : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", id))
    ])
    error_message = "Los identificadores municipales deben ser UUID de usuarios registrados."
  }
}

variable "secret_version" {
  type    = number
  default = 1
}

variable "github_repository" {
  type    = string
  default = "fpl81660@204938709/AguaFixAPI@1366764034"
}

variable "github_oidc_provider_arn" {
  type    = string
  default = null
}
