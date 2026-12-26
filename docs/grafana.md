# Grafana

Grafana is installed by the kube-prometheus-stack chart in the `observability` namespace.

## The admin Secret

The Grafana admin username and password are stored encrypted in `k8s/secrets/grafana-admin.sops.yaml` (see `secrets.md`). The chart reads the Secret through `grafana.admin.existingSecret`. Without it, the chart generates a new random password on every render, which keeps the Argo CD app OutOfSync and changes the password on every sync.

The Secret must be applied before Grafana is synced, for example after the cluster is rebuilt.

## Changing the password

Grafana stores the admin password in its own database after the first start, so updating the Secret alone does not change the password of a running Grafana. The password must also be reset inside Grafana.

1. Change `admin-password` in the encrypted file. `openssl rand -base64 24` generates a random one.

   ```
   sops k8s/secrets/grafana-admin.sops.yaml
   ```

2. Apply it (see `secrets.md`) and commit the file.

3. Reset the password inside the running Grafana. Replace `<password>` with the new password.

   ```
   kubectl exec -n observability deploy/prometheus-grafana -c grafana -- grafana cli admin reset-admin-password <password>
   ```
