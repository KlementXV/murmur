{{- define "murmur.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "murmur.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else if contains (include "murmur.name" .) .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name (include "murmur.name" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "murmur.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
app.kubernetes.io/name: {{ include "murmur.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/* Selector labels; call with (dict "ctx" . "component" "murmur") */}}
{{- define "murmur.selectorLabels" -}}
app.kubernetes.io/name: {{ include "murmur.name" .ctx }}
app.kubernetes.io/instance: {{ .ctx.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{/* registry/repository:tag@digest; call with (dict "image" .Values.image "global" .Values.global "default" (printf "v%s" .Chart.AppVersion)) */}}
{{- define "murmur.image" -}}
{{- $registry := default .image.registry .global.imageRegistry -}}
{{- $tag := default .default .image.tag -}}
{{- $ref := printf "%s:%s" .image.repository $tag -}}
{{- if $registry }}{{ $ref = printf "%s/%s" $registry $ref }}{{ end -}}
{{- if .image.digest }}{{ $ref = printf "%s@%s" $ref .image.digest }}{{ end -}}
{{- $ref -}}
{{- end }}

{{- define "murmur.imagePullSecrets" -}}
{{- with .Values.global.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}

{{- define "murmur.secretName" -}}
{{- default (include "murmur.fullname" .) .Values.existingSecret }}
{{- end }}

{{- define "murmur.hermesHost" -}}
{{- printf "%s-hermes" (include "murmur.fullname" . | trunc 56 | trimSuffix "-") }}
{{- end }}

{{/* The ingress hosts and allowedHosts, for MURMUR_ALLOWED_HOSTS, where *.example.com is written .example.com. */}}
{{- define "murmur.allowedHosts" -}}
{{- $hosts := list -}}
{{- if .Values.ingress.enabled }}
{{- range .Values.ingress.hosts }}{{ $hosts = append $hosts (.host | default "" | trimPrefix "*") }}{{ end }}
{{- end }}
{{- concat $hosts .Values.allowedHosts | compact | uniq | join "," -}}
{{- end }}

{{/* A secret value: the one given, else the one installed, else a new one. */}}
{{- define "murmur.secretValue" -}}
{{- if .given }}{{ .given | b64enc }}{{ else if hasKey .old .key }}{{ index .old .key }}{{ else }}{{ randAlphaNum 40 | b64enc }}{{ end -}}
{{- end }}

{{/*
The chart's Secret data. Worked out once per render: the Secret and the pods'
checksums must see the same generated values, or the next upgrade restarts both.
*/}}
{{- define "murmur.secretData" -}}
{{- if not (hasKey .Values "_secretData") }}
{{- $old := (lookup "v1" "Secret" .Release.Namespace (include "murmur.fullname" .)).data | default dict }}
{{- $data := dict
  "murmur-password" (include "murmur.secretValue" (dict "given" .Values.auth.password "old" $old "key" "murmur-password"))
  "hermes-password" (include "murmur.secretValue" (dict "given" .Values.hermesAuth.password "old" $old "key" "hermes-password"))
  "hermes-secret" (include "murmur.secretValue" (dict "given" .Values.hermesAuth.secret "old" $old "key" "hermes-secret")) }}
{{- $_ := set .Values "_secretData" (toYaml $data) }}
{{- end }}
{{- .Values._secretData }}
{{- end }}
