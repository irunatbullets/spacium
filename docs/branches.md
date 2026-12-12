# Branch and image model

How CI decides what to build, and how the `experimental` image stays isolated.

## Branches

| Branch | Built images | Tag | Signed |
|---|---|---|---|
| `main` | `spacium`, `spacium-nvidia` (silent alias `spacium-nvidia-open`), `spacium-legacy` (silent alias `spacium-nouveau`) | `latest` (+ date) | yes |
| `testing` | `spacium`, `spacium-nvidia` (silent alias `spacium-nvidia-open`), `spacium-legacy` (silent alias `spacium-nouveau`) | `testing` | no |
| `experimental` | `spacium-experimental` only | `latest` (+ date) | no |

The `setup` job in `.github/workflows/update-image.yml` selects the matrix:

- A push to `experimental`, or a PR whose head or base is `experimental`, builds
  only the `experimental` variant.
- Everything else builds the three stable variants.

This means experimental changes can never publish a stable image: the only image
built from the experimental branch is `spacium-experimental`. Pull requests do
not push images at all.

Scheduled runs happen on `main`, but when a new Bazzite base is detected they also
rebuild `spacium-experimental` from the `experimental` branch (matrix entry with
`ref: experimental`), so the experimental image does not drift behind the stable
images.

The experimental image uses the standard `bazzite-gnome` base. Driver-specific
experiments (NVIDIA open/legacy) still need a manual build of that variant.

## Promotion

Merging `experimental` into `main` is the promotion step - after the merge, the
normal stable build runs with the promoted content. Keep the branch current by
merging `main` into `experimental` regularly; resolve conflicts on the
experimental branch, not during promotion.

## Base image pulls

The three Bazzite bases are separate images, but they share most layers (same
Fedora/Bazzite content, different kernel/driver bits). Container storage
deduplicates layers by digest, so pulling the second and third image into the
same storage reuses everything already present.

Today each matrix entry runs in its own GitHub Actions runner, so there is no
shared storage between them and the shared layers are downloaded again for each
job. The practical ways to get "almost one pull":

1. **Build all variants in one job** (a loop, or three sequential build steps).
   The first pull fills the storage; the next two only fetch the differing
   layers. Since `max-parallel` is already 1, no parallelism is lost. Downside:
   one failing build stops the rest, and the job is longer.
2. **Use a self-hosted runner with persistent storage.** Layers stay cached
   between workflow runs, which also speeds up rebuilds.
3. Registry-side caching (for example BuildKit `--cache-from`/`--cache-to`) can
   help with build layers, but it is more machinery and does not change the fact
   that the three base images are distinct references.

Note that ghcr already deduplicates blobs on the registry side; the waste is the
per-runner download, not registry storage.
