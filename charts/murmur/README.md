# Murmur Helm chart

Murmur with its own Hermes on Kubernetes, the way `docker-compose.yml` runs them: Murmur on port 3000, and Hermes beside it, reachable only from inside the cluster.

```sh
helm install murmur ./charts/murmur -n murmur --create-namespace
kubectl -n murmur get secret murmur -o jsonpath='{.data.murmur-password}' | base64 -d; echo
kubectl -n murmur port-forward svc/murmur 3000:3000   # then http://localhost:3000
```

On first run, choose the Hermes built into Murmur.

## Values

| Value | Default | |
|---|---|---|
| `global.imageRegistry` | `""` | Pull every image from this registry instead (a mirror). |
| `global.imagePullSecrets` | `[]` | `[{name: regcred}]` for a private registry. |
| `image.registry` / `repository` / `tag` / `digest` | `ghcr.io` / `getumbrel/murmur` / appVersion / `""` | Murmur's image. |
| `auth.password` | generated | Murmur's sign-in password (`MURMUR_PASSWORD`). |
| `hermesAuth.password` / `secret` | generated | How Murmur signs in to its Hermes. |
| `existingSecret` | `""` | Your own Secret with `murmur-password`, `hermes-password` and `hermes-secret`. |
| `ingress.enabled` / `hosts` / `tls` / `className` | off | Its hosts are added to `MURMUR_ALLOWED_HOSTS`. |
| `allowedHosts` / `allowedOrigins` | `[]` | Other names Murmur answers to; origins when a proxy rewrites `Host`. |
| `persistence.*` | 1Gi | Murmur's `/data`. |
| `hermes.enabled` | `true` | Off, Murmur asks for a Hermes it finds or is given. |
| `hermes.image.*` | the image `docker-compose.yml` pins | |
| `hermes.persistence.*` | 10Gi | Agents, memories and chats. |
| `extraEnv`, `hermes.extraEnv` | `[]` | More settings, from [STANDALONE.md](../../docs/STANDALONE.md). |

Generated passwords are kept across upgrades. Volumes are kept on uninstall (`helm.sh/resource-policy: keep`).

Behind an ingress, serve Murmur over HTTPS: its cookie is marked `Secure` when the proxy sends `X-Forwarded-Proto: https`.
