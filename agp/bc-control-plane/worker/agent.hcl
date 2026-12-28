# OpenBao agent config of bc-control-plane-worker. Role agp-worker (ServiceAccount agp-apps/bc-control-plane-worker), policies agp-worker + agp-cp-worker.
# See api/agent.hcl for the conventions. UNVERIFIED until the live agent test of task 29.5.
auto_auth {
  method "kubernetes" {
    mount_path = "auth/kubernetes"
    config = {
      role       = "agp-worker"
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
{{- with secret "secret/data/agp/worker/config" -}}{{ .Data.data.CURSOR_MAC_KEY }}{{- end -}}
EOT
}
template {
  destination = "/openbao/secrets/openbao-ca.crt"
  perms       = "0440"
  contents    = <<EOT
{{ file "/etc/openbao-ca/ca.crt" }}
EOT
}
template {
  destination = "/openbao/secrets/openbao-client.crt"
  perms       = "0440"
  contents    = <<EOT
{{- with pkiCert "pki/issue/agp-workload" "uri_sans=spiffe://agp/ns/agp-apps/sa/bc-control-plane-worker" "ttl=24h" -}}
{{ .Cert }}{{ .CA }}
{{ .Key | writeToFile "/openbao/secrets/openbao-client.key" "100" "1000" "0640" }}
{{- .CA | writeToFile "/openbao/secrets/workload-ca.crt" "100" "1000" "0640" -}}
{{- end -}}
EOT
}template {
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
# Temporal mTLS (worker only). The client certificate is the workload certificate of ADR-OPS-006 (SPIFFE URI SAN, the identity the
# server checks against AGP_WORKER_IDENTITY). Server and client CA: the AGP PKI root, which signs both sides in Phase 0.
# PENDING: the Temporal frontend is not deployed; if it uses another CA, change the two CA templates only.
template {
  destination = "/openbao/secrets/temporal-client.crt"
  perms       = "0440"
  contents    = <<EOT
{{- with pkiCert "pki/issue/agp-workload" "uri_sans=spiffe://agp/ns/agp-apps/sa/bc-control-plane-worker" "ttl=24h" -}}
{{ .Cert }}{{ .CA }}
{{ .Key | writeToFile "/openbao/secrets/temporal-client.key" "100" "1000" "0640" }}
{{- end -}}
EOT
}
template {
  destination = "/openbao/secrets/temporal-server-ca.crt"
  perms       = "0440"
  contents    = <<EOT
{{ file "/etc/openbao-ca/ca.crt" }}
EOT
}
# writeToFile needs owner write (0640): the secrets volume survives agent restarts, and a 0440 key cannot be rewritten (2026-12-27).
template {
  destination = "/openbao/secrets/temporal-client-ca.crt"
  perms       = "0440"
  contents    = <<EOT
{{ file "/etc/openbao-ca/ca.crt" }}
EOT
}