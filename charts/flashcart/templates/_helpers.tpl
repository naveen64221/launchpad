{{/* Common labels for every object */}}
{{- define "flashcart.labels" -}}
app.kubernetes.io/part-of: flashcart
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{/* Security settings shared by our own containers: no root, no privilege escalation */}}
{{- define "flashcart.containerSecurity" -}}
securityContext:
  allowPrivilegeEscalation: false
  runAsNonRoot: true
  capabilities:
    drop: ["ALL"]
{{- end }}
