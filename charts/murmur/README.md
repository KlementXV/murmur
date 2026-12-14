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
| `image.registry` / `repository` / `tag` / `digest` | `ghcr.io` / `getumbrel/murmur` / `v` + appVersion / `""` | Murmur's image. |
| `auth.password` | generated | Murmur's sign-in password (`MURMUR_PASSWORD`). |
| `hermesAuth.password` / `secret` | generated | How Murmur signs in to its Hermes. |
| `existingSecret` | `""` | Your own Secret with `murmur-password`, `hermes-password` and `hermes-secret`. |
| `ingress.enabled` / `hosts` / `tls` / `className` | off | Its hosts are added to `MURMUR_ALLOWED_HOSTS`. |
| `allowedHosts` / `allowedOrigins` | `[]` | Other names Murmur answers to; origins when a proxy rewrites `Host`. |
| `persistence.*` | 1Gi | Murmur's `/data`. |
| `hermes.enabled` | `true` | Off, Murmur asks for a Hermes it finds or is given. |
| `hermes.image.*` | the image `docker-compose.yml` pins | Pinned by digest: to use another tag, change `digest` too, or empty it. |
| `hermes.persistence.*` | 10Gi | Agents, memories and chats. |
| `extraEnv`, `hermes.extraEnv` | `[]` | More settings, from [STANDALONE.md](../../docs/STANDALONE.md). |

Generated passwords are kept across upgrades. That needs Helm to read the installed Secret: with a tool that only renders the chart (Argo CD, `helm template`), set the passwords or `existingSecret`, or they change at every sync. Volumes are kept on uninstall (`helm.sh/resource-policy: keep`).

The first start of Hermes takes up to a few minutes, and it uses about 600 MB of memory while idle.

Behind an ingress, let it pass large uploads for the files sent to agents (ingress-nginx stops at 1 MB unless the annotation `nginx.ingress.kubernetes.io/proxy-body-size` raises it; Murmur takes 100 MB), and serve Murmur over HTTPS: its cookie is marked `Secure` when the proxy sends `X-Forwarded-Proto: https`.
