# Secrets

Secrets are committed to git in `k8s/secrets/*.sops.yaml`. Names and namespaces are readable, but each value is encrypted with [SOPS](https://github.com/getsops/sops) to the SSH key `~/.ssh/id_ed25519`, the same key the `rpi` and `tyler-precision-tower` repos use. `.sops.yaml` lists the keys that can decrypt.

| File | Used by |
|---|---|
| `alertmanager-ntfy` | Alertmanager, to send alerts to ntfy (see `alerts.md`) |
| `grafana-admin` | Grafana's admin login (see `grafana.md`) |
| `operator-oauth` | The Tailscale operators on neptune and the tower (see `tailscale.md`) |

`duckdns-token` is not here. It is still created by hand (see `ddns.md`).

Argo CD does not apply these files, because it can't decrypt them. That keeps the private key out of the cluster, but a changed Secret must be applied by hand.

On a new machine, install the tools with `brew install sops age` and copy the SSH key over.

## Applying

Run this from the repo root after changing a Secret, or before the first Argo CD sync on a rebuilt cluster. `kubectl config get-contexts` lists the contexts.

```
scripts/apply-secrets.sh <context>
```

To apply only some of them, add the file paths to the end of the command.

## Changing a value

1. Open the file. It is decrypted in your editor and encrypted again when you save.

   ```
   sops k8s/secrets/<name>.sops.yaml
   ```

2. Apply it, then commit the file.

## Gotchas

- The SSH key has a passphrase, and SOPS asks for it on every decrypt. It does not use ssh-agent or the macOS Keychain. Run these commands in a real terminal, because without one SOPS can't ask and fails.
- This repo is public, so old encrypted versions can be downloaded forever. If the SSH key leaks, replacing it is not enough. Every secret value must be changed too.
- If the SSH key is lost, the files can't be decrypted. Keep a copy of the key or the values in a password manager.
- Never commit a decrypted file. Only `*.sops.yaml` files belong in `k8s/secrets`, and `.gitignore` ignores everything else there.
