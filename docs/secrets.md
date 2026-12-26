# Secrets

Edit and apply:

```
sops k8s/secrets/<name>.sops.yaml
sops decrypt k8s/secrets/<name>.sops.yaml | kubectl apply -f -
```
