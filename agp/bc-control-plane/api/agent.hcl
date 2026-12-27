# OpenBao agent config of bc-control-plane-api. Role agp-api (ServiceAccount agp-apps/bc-control-plane-api), policies agp-api + agp-cp-api.
# Address and CA come from BAO_ADDR / BAO_CACERT set by the openbao-agent Component. Secret NAMES below are the file names of
# services/bc-control-plane/src/app/secrets.ts (SECRET_NAMES); nothing here holds a value.
auto_auth {
  method "kubernetes" {
    mount_path = "auth/kubernetes"
    config = {
      role       = "agp-api"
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
# Signed pagination cursors: HMAC key, one KV v2 secret per service (deploy/openbao/agp-config.md convention).
template {
  destination          = "/openbao/secrets/cursor-mac-key"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "secret/data/agp/api/config" -}}{{ .Data.data.CURSOR_MAC_KEY }}{{- end -}}
EOT
}
# Database passwords: static roles of the OpenBao database engine (A-050). The login name is the role itself.
template {
  destination          = "/openbao/secrets/db-agp-mod-governance-control-password"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "database/static-creds/agp_mod_governance_control" -}}{{ .Data.password }}{{- end -}}
EOT
}
template {
  destination          = "/openbao/secrets/db-agp-mod-audit-service-password"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "database/static-creds/agp_mod_audit_service" -}}{{ .Data.password }}{{- end -}}
EOT
}
template {
  destination          = "/openbao/secrets/db-agp-audit-appender-password"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "database/static-creds/agp_audit_appender" -}}{{ .Data.password }}{{- end -}}
EOT
}
template {
  destination          = "/openbao/secrets/db-agp-platform-audit-reader-password"
  perms                = "0440"
  error_on_missing_key = true
  contents             = <<EOT
{{- with secret "database/static-creds/agp_platform_audit_reader" -}}{{ .Data.password }}{{- end -}}
EOT
}
# The OpenBao server CA, from the openbao-ca ConfigMap the Component mounts, so the KMS transport can verify the server (task 29.2).
template {
  destination = "/openbao/secrets/openbao-ca.crt"
  perms       = "0440"
  contents    = <<EOT
{{ file "/etc/openbao-ca/ca.crt" }}
EOT
}
# Workload certificate for mTLS to OpenBao (ADR-OPS-006): one short-lived certificate, SPIFFE URI SAN, from the pki role agp-workload.
# Certificate and key come from ONE issue call, so they match. UNVERIFIED until the live agent test of task 29.5 (writeToFile owner
# "100" and group "1000" are the agent's uid and gid).
# writeToFile needs owner write (0640): the secrets volume survives agent restarts, and a 0440 key cannot be rewritten (2026-12-27).
template {
  destination = "/openbao/secrets/openbao-client.crt"
  perms       = "0440"
  contents    = <<EOT
{{- with pkiCert "pki/issue/agp-workload" "uri_sans=spiffe://agp/ns/agp-apps/sa/bc-control-plane-api" "ttl=24h" -}}
{{ .Cert }}{{ .CA }}
{{ .Key | writeToFile "/openbao/secrets/openbao-client.key" "100" "1000" "0640" }}
{{- end -}}
EOT
}