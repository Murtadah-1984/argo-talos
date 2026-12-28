# OpenBao agent config of bc-control-plane-audit. Role agp-audit (ServiceAccount agp-system/bc-control-plane-audit), policy agp-cp-audit.
# See api/agent.hcl for the conventions. UNVERIFIED until the live agent test of task 29.5.
auto_auth {
  method "kubernetes" {
    mount_path = "auth/kubernetes"
    config = {
      role       = "agp-audit"
      token_path = "/var/run/secrets/openbao/token"
    }
  }
  # The KMS transport sends this token on every Transit call and re-reads the file on each request (task 29.2).
  sink "file" {
    config = {
      path = "/openbao/secrets/openbao-token"
      mode = 0440
    }
  }
}
template_config {
  exit_on_retry_failure = true
}
template {
  destination          = "/openbao/secrets/cursor-mac-key"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "secret/data/agp/audit/config" -}}{{ .Data.data.CURSOR_MAC_KEY }}{{- end -}}
EOT
}
template {
  destination = "/openbao/secrets/openbao-ca.crt"
  perms       = "0440"
  contents    = <<EOT
{{ file "/etc/openbao-ca/ca.crt" }}
EOT
}
# writeToFile needs owner write (0640): the secrets volume survives agent restarts, and a 0440 key cannot be rewritten (2026-12-27).
template {
  destination = "/openbao/secrets/openbao-client.crt"
  perms       = "0440"
  contents    = <<EOT
{{- with pkiCert "pki/issue/agp-workload" "uri_sans=spiffe://agp/ns/agp-system/sa/bc-control-plane-audit" "ttl=24h" -}}
{{ .Cert }}{{ .CA }}
{{ .Key | writeToFile "/openbao/secrets/openbao-client.key" "100" "1000" "0640" }}
{{- .CA | writeToFile "/openbao/secrets/workload-ca.crt" "100" "1000" "0640" -}}
{{- end -}}
EOT
}template {
  destination          = "/openbao/secrets/db-agp-audit-appender-password"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "database/static-creds/agp_audit_appender" -}}{{ .Data.password }}{{- end -}}
EOT
}
