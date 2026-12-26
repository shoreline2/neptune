#!/usr/bin/env bash
# Decrypt k8s/secrets/*.sops.yaml and apply them to a cluster (see docs/secrets.md).
# Usage: scripts/apply-secrets.sh <kubectl-context> [file...]
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <kubectl-context> [file...]" >&2
  exit 1
fi
context=$1
shift
if [ $# -eq 0 ]; then
  set -- "$(dirname "$0")"/../k8s/secrets/*.sops.yaml
fi

for file in "$@"; do
  # Decrypt first, so a failure stops here before anything is applied
  manifest=$(sops decrypt "$file")
  # Not encrypted, so read it directly: each decrypt asks for the key's passphrase
  namespace=$(awk '$1 == "namespace:" { print $2; exit }' "$file")

  kubectl --context "$context" get namespace "$namespace" >/dev/null 2>&1 ||
    kubectl --context "$context" create namespace "$namespace"
  # Server-side, so the values aren't copied into a last-applied annotation
  printf '%s\n' "$manifest" |
    kubectl --context "$context" apply --server-side --force-conflicts -f -
done
