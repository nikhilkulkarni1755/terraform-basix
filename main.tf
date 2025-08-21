# main.tf
terraform {
  required_version = ">= 1.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.1"
    }
  }
}

# Configure the Docker Provider
provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# Variables
variable "app_name" {
  description = "Application name"
  type        = string
  default     = "fastapi-app"
}

variable "app_port" {
  description = "Application port"
  type        = number
  default     = 8000
}

variable "host_port" {
  description = "Host port to expose"
  type        = number
  default     = 8080
}

variable "image_tag" {
  description = "Docker image tag"
  type        = string
  default     = "latest"
}

# Build Docker image
resource "docker_image" "fastapi_image" {
  name = "${var.app_name}:${var.image_tag}"
  
  build {
    context = "."
    dockerfile = "Dockerfile"
    tag = ["${var.app_name}:${var.image_tag}"]
  }
  
  # Force rebuild when Dockerfile or app files change
  triggers = {
    dockerfile_hash = filemd5("${path.module}/Dockerfile")
    app_hash       = filemd5("${path.module}/app/main.py")
    requirements_hash = filemd5("${path.module}/requirements.txt")
  }
}

# Create Docker network
resource "docker_network" "fastapi_network" {
  name = "${var.app_name}-network"
}

# Run FastAPI container
resource "docker_container" "fastapi_container" {
  name  = var.app_name
  image = docker_image.fastapi_image.image_id
  
  # Port mapping
  ports {
    internal = var.app_port
    external = var.host_port
  }
  
  # Network
  networks_advanced {
    name = docker_network.fastapi_network.name
  }
  
  # Environment variables
  env = [
    "PYTHONPATH=/app",
    "ENVIRONMENT=local"
  ]
  
  # Restart policy
  restart = "unless-stopped"
  
  # Health check
  healthcheck {
    test = ["CMD", "curl", "-f", "http://localhost:${var.app_port}/health"]
    interval = "30s"
    timeout = "3s"
    retries = 3
    start_period = "5s"
  }
  
  # Wait for image to be built
  depends_on = [docker_image.fastapi_image]
}

# Outputs
output "application_url" {
  description = "URL to access the FastAPI application"
  value       = "http://localhost:${var.host_port}"
}

output "container_name" {
  description = "Docker container name"
  value       = docker_container.fastapi_container.name
}

output "container_id" {
  description = "Docker container ID"
  value       = docker_container.fastapi_container.id
}

output "api_docs_url" {
  description = "URL to access the API documentation"
  value       = "http://localhost:${var.host_port}/docs"
}
