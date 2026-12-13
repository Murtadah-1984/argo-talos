# OpenBao agent config for the agent-path test (agp-apps/agp-openbao-agent-test-1).
# Address and CA come from BAO_ADDR / BAO_CACERT set by the openbao-agent Component.
# No token sink: the agent keeps its token in memory and only renders the template below.

auto_auth {
  method "kubernetes" {
    mount_path = "auth/kubernetes"
    config = {
      role       = "agp-test"
      token_path = "/var/run/secrets/openbao/token"
    }
  }
}

template_config {
  exit_on_retry_failure = true
}

template {
  destination          = "/openbao/secrets/example-key"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "secret/data/agp/api/config" -}}{{ .Data.data.EXAMPLE_KEY }}{{- end -}}
EOT
}
