variable "REGISTRY" {
    default = "docker.io"
}

variable "REGISTRY_USER" {
    default = "ashleykza"
}

variable "APP" {
    default = "kohya"
}

variable "RELEASE" {
    default = "27.0.0"
}

variable "BASE_IMAGE_REPOSITORY" {
    default = "ashleykza/runpod-base"
}

variable "BASE_IMAGE_VERSION" {
    default = "2.6.3"
}

variable "APP_MANAGER_VERSION" {
    default = "2.0.0"
}

group "default" {
    targets = ["cu128-py311"]
}

group "all" {
    targets = [
        "cu128-py311",
    ]
}

# Kohya_ss v27 requires PyTorch 2.11 (CUDA 12.8), Python 3.11 and driver R570+,
# so the CUDA 12.4 variant has been dropped.
target "cu128-py311" {
    dockerfile = "Dockerfile"
    tags = ["${REGISTRY}/${REGISTRY_USER}/${APP}:cu128-py311-${RELEASE}"]
    args = {
        RELEASE             = "${RELEASE}"
        BASE_IMAGE          = "${BASE_IMAGE_REPOSITORY}:${BASE_IMAGE_VERSION}-python3.11-cuda12.8.1-torch2.11.0"
        KOHYA_VERSION       = "v${RELEASE}"
        APP_MANAGER_VERSION = "${APP_MANAGER_VERSION}"
    }
}
