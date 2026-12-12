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

- `image-name` = `spacium` (not `spacium-nvidia-open` / `spacium-legacy`)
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

## B2 (Declined) - Unpinned DMS clone at build time

Decision: kept unpinned on purpose so updates to DMS (and the Niri defaults it
ships) flow into new builds. The `test -f` guard still fails the build loudly if
the upstream layout changes.

`Containerfile`:

```dockerfile
RUN git clone --depth=1 https://github.com/AvengeMedia/DankMaterialShell.git /tmp/dms && \
    test -f /tmp/dms/core/internal/config/embedded/niri.kdl && ...
```

Two builds on different days can produce different images, and a compromised or
broken upstream `main` goes directly into the image. The `test -f` guard only catches
a moved `niri.kdl`, not changed contents.

If reproducibility is ever needed, pin a commit and document how to bump it:

```dockerfile
ARG DMS_COMMIT=<sha>
RUN git clone https://github.com/AvengeMedia/DankMaterialShell.git /tmp/dms && \
    git -C /tmp/dms checkout "${DMS_COMMIT}" && ...
```

The existing comment about failing loudly when DMS changes its layout
is good - keep that behaviour.

## B3 (Accepted) - COPR repos and `-git` packages are unpinned

Decision: intentionally unpinned, so niri/DMS/Dux updates flow into new builds.
The maintenance branch records the exact installed versions in
`/usr/share/spacium/package-versions.txt` at build time, which is enough to
inspect what an existing image contains without blocking updates.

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
commit can build different images. This is accepted as the price of tracking updates;
if a specific package ever needs to be held back, pin just that package
(`name-version-release`) rather than the whole set.

Also note that `copr enable` writes repo files into the image and they are only
disabled at the end of the script. That is fine for a successful build, but the
build should fail closed anyway (`set -e` is active).

## B4 (Declined) - Base digests are tracked but not used

Decision: the base images stay on the floating `:stable` tags on purpose. The
digest file is only a change detector so a new Bazzite release triggers a build.

`.github/bazzite-digests` stores the manifest digests of the three base images,
but the workflow builds from the floating `:stable` tags:

```yaml
base_image: "ghcr.io/ublue-os/bazzite-gnome:stable"
```

The digest file is only used to decide *when* to rebuild. This is accepted: the
build follows `:stable`, and local builds are not reproducible by design. If an
exact rebuild is ever needed, use the digest from the file as `BASE_IMAGE`, e.g.
`ghcr.io/ublue-os/bazzite-gnome@sha256:...`.

## B5 (Fixed) - `SHA_HEAD_SHORT` was dead

The maintenance branch removed the unused build arg from the `Justfile` `build`
recipe; the `Containerfile` never declared it.

## What is already good

- The `buildctx` scratch stage keeps `build_files/` out of the final image.
- Cache/tmpfs mounts around `build.sh` keep package-manager cruft out of the layer.
- `bootc container lint` runs at the end of the build.
- COPRs are disabled again after installation.
