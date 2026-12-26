# neptune

Observability cluster (Prometheus, Loki, Grafana) on OCI's free tier, reached only over Tailscale. Terraform in `iac/` creates the cluster, and Argo CD deploys `argocd/apps`. Syncs are manual.

- Grafana: http://neptune-grafana
- Argo CD: https://neptune-argocd (self-signed certificate)
- kubectl: `tailscale configure kubeconfig neptune-k8s-operator`

If Tailscale is down, set `admin_cidrs` to your IP, run `terraform apply`, and use `oci ce cluster create-kubeconfig`.

## Secrets

Encrypted with [SOPS](https://github.com/getsops/sops). Argo CD does not apply them.

```
sops k8s/secrets/<name>.sops.yaml
sops decrypt k8s/secrets/<name>.sops.yaml | kubectl apply -f -
```

A new Grafana password must also be set with `grafana cli admin reset-admin-password` in the Grafana pod.

## Rebuilding

After `terraform apply`:

```
kubectl create namespace argocd
kubectl create namespace observability
kubectl create namespace tailscale
for f in k8s/secrets/*; do sops decrypt $f | kubectl apply -f -; done

kubectl apply --server-side -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.2/manifests/install.yaml
kubectl patch cm argocd-cm -n argocd --type merge -p '{"data":{"users.anonymous.enabled":"true"}}'
kubectl patch cm argocd-rbac-cm -n argocd --type merge -p '{"data":{"policy.default":"role:admin"}}'
kubectl apply -f argocd/root-app.yaml
```

Until Tailscale is synced, reach Argo CD with `kubectl port-forward svc/argocd-server -n argocd 8080:443`.

The volume is deleted along with its PVC unless its PV is patched to `Retain`. After recreating the PVC, patch the PV and update `observability_volume_id` in `iac/neptune.auto.tfvars` so backups continue.

## Replacing the node

Node pool changes only apply to new nodes. Delete the node with `oci ce node-pool delete-node --is-decrement-size false`. The cluster is down for 5 to 10 minutes, and OKE logs `QuotaExceeded` until the old node is gone.

## Tailscale

The operators on neptune and the tower share an OAuth client with write access to Devices Core, Auth Keys and Services, tagged `tag:k8s-operator`. The tailnet policy needs:

```
"tagOwners": {
  "tag:k8s-operator": [],
  "tag:k8s": ["tag:k8s-operator"],
  "tag:argocd": ["tag:k8s-operator"],
},
"grants": [
  {
    "src": ["tag:argocd"],
    "dst": ["tag:k8s-operator"],
    "ip":  ["tcp:443"],
    "app": {
      "tailscale.com/cap/kubernetes": [{"impersonate": {"groups": ["argocd-neptune"]}}],
    },
  },
],
```

## tyler-precision-tower

Argo CD also deploys to the k3s cluster at home, through the Tailscale operator there. That operator has to be installed by hand the first time, or if a bad sync breaks it:

```
kubectl config use-context tyler-precision-tower
kubectl create namespace tailscale
sops decrypt k8s/secrets/operator-oauth.sops.yaml | kubectl apply -f -
helm upgrade --install tailscale-operator tailscale-operator \
  --repo https://pkgs.tailscale.com/helmcharts --version 1.104.7 \
  -n tailscale -f k8s/tyler-precision-tower/tailscale-operator-values.yaml
kubectl apply -f k8s/tyler-precision-tower/rbac/
```
