# Build and reproducibility

Files: `Containerfile`, `build_files/build.sh`, `.github/workflows/update-image.yml`

## B1 (High) - Variant images embed the wrong `image-info.json`

`build_files/build.sh` reads `IMAGE_NAME` and `IMAGE_VARIANT` from the environment:

```bash
IMAGE_NAME="${IMAGE_NAME:-spacium}"
IMAGE_VARIANT="${IMAGE_VARIANT:-}"
...
IMAGE_REF="ostree-image-signed:docker://ghcr.io/irunatbullets/${FULL_NAME}"
```

But the `Containerfile` only declares `BASE_IMAGE` and `IMAGE_TAG`, and the workflow
only passes those two (`update-image.yml`, "Build Image" step). Buildah does not
forward the runner's environment into the build, so every variant gets the defaults:

- `image-name` = `spacium` (not `spacium-nvidia` / `spacium-nouveau`)
- `image-ref` = `ostree-image-signed:docker://ghcr.io/irunatbullets/spacium`
- only `image-tag` differs

Anything that reads `/usr/share/ublue-os/image-info.json` (ujust helpers, image
name/logo displays, update tooling) will show the wrong name/ref on the variants.

Suggested fix - declare the args in the `Containerfile`:

```dockerfile
ARG IMAGE_NAME=spacium
ARG IMAGE_VARIANT=
```

and pass them from the workflow matrix:

```yaml
build-args: |
  BASE_IMAGE=${{ matrix.base_image }}
  IMAGE_NAME=${{ env.IMAGE_NAME }}
  IMAGE_VARIANT=${{ matrix.variant }}
  IMAGE_TAG=${{ env.DEFAULT_TAG }}
```

`build.sh` already handles an empty variant, so no further changes are needed there.

Related: the registry/owner in `IMAGE_REF` is hard-coded to `irunatbullets`. If the
repository is ever forked or renamed, the metadata points at the wrong image. Consider
passing the full image ref as a build arg instead.

## B2 (Medium) - Unpinned DMS clone at build time

`Containerfile`:

```dockerfile
RUN git clone --depth=1 https://github.com/AvengeMedia/DankMaterialShell.git /tmp/dms && \
    test -f /tmp/dms/core/internal/config/embedded/niri.kdl && ...
```

Two builds on different days can produce different images, and a compromised or
broken upstream `main` goes directly into the image. The `test -f` guard only catches
a moved `niri.kdl`, not changed contents.

Suggested fix - pin a commit and document how to bump it:

```dockerfile
ARG DMS_COMMIT=<sha>
RUN git clone https://github.com/AvengeMedia/DankMaterialShell.git /tmp/dms && \
    git -C /tmp/dms checkout "${DMS_COMMIT}" && ...
```

Alternatively, vendor the `.kdl` files into `system_files/` and update them
intentionally. The existing comment about failing loudly when DMS changes its layout
is good - keep that behaviour.

## B3 (Medium) - COPR repos and `-git` packages are unpinned

`build.sh` enables three COPRs and installs from them:

```bash
dnf5 -y copr enable irunatbullets/spacium-extras
dnf5 -y copr enable duxlabs/dms
dnf5 -y copr enable duxlabs/dux-repo
...
    dux-calendar-git \
    dux-search \
    dux-gop \
    dux-files \
    dms \
```

`dux-calendar-git` (and potentially the others) can change at any time, so the same
commit can build different images. Suggested options:

- Pin the important packages (`name-version-release`) and bump them deliberately.
- At minimum, record the resolved versions in the build log (`dnf5 repoquery --installed`)
  so an image can be rebuilt.
- Rebuild regularly anyway (see C2) so the image does not silently drift.

Also note that `copr enable` writes repo files into the image and they are only
disabled at the end of the script. That is fine for a successful build, but the
build should fail closed anyway (`set -e` is active).

## B4 (Medium) - Base digests are tracked but not used

`.github/bazzite-digests` stores the manifest digests of the three base images, but
the workflow builds from the floating `:stable` tags:

```yaml
base_image: "ghcr.io/ublue-os/bazzite-gnome:stable"
```

The digest file is only used to decide *when* to rebuild, so a build can pick up a
different base than the one that triggered it, and local builds are never
reproducible.

Suggested fix - use the digest from the file as `BASE_IMAGE` in CI, e.g.
`ghcr.io/ublue-os/bazzite-gnome@sha256:...`, keeping the tag in the digest-check job
for update detection. This also makes it possible to rebuild an old image exactly.

## B5 (Low) - `SHA_HEAD_SHORT` is dead

`Justfile` (`build` recipe) passes:

```bash
BUILD_ARGS+=("--build-arg" "SHA_HEAD_SHORT=$(git rev-parse --short HEAD)")
```

but the `Containerfile` never declares `ARG SHA_HEAD_SHORT`, so it is ignored.
Either declare it and use it (for example in an OCI label or `image-info.json`), or
drop it from the recipe.

## What is already good

- The `buildctx` scratch stage keeps `build_files/` out of the final image.
- Cache/tmpfs mounts around `build.sh` keep package-manager cruft out of the layer.
- `bootc container lint` runs at the end of the build.
- COPRs are disabled again after installation.
