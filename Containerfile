ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-gnome:stable

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS buildctx
COPY build_files /ctx/

FROM ${BASE_IMAGE} AS base

# Re-declared here because ARGs declared before FROM are not visible in a stage.
ARG IMAGE_TAG=latest
ARG IMAGE_NAME=spacium
ARG IMAGE_VARIANT=
ARG IMAGE_REGISTRY=ghcr.io/irunatbullets
# Pin the DMS commit so builds are reproducible. Bump this deliberately and
# re-check that core/internal/config/embedded still has the expected layout.
ARG DMS_COMMIT=2e04a1ef5beb356046575a76f048642b615d0bee

COPY system_files/etc/ /etc/
COPY system_files/usr/ /usr/

# Import upstream DMS Niri defaults into skel.
# This intentionally fails if DMS changes its config layout.
RUN git clone https://github.com/AvengeMedia/DankMaterialShell.git /tmp/dms && \
    git -C /tmp/dms checkout --detach "${DMS_COMMIT}" && \
    test -f /tmp/dms/core/internal/config/embedded/niri.kdl && \
    install -d /etc/skel/.config/niri/dms && \
    git -C /tmp/dms rev-parse HEAD > /etc/skel/.config/niri/.dms-config-commit && \
    install -Dm644 \
        /tmp/dms/core/internal/config/embedded/niri.kdl \
        /etc/skel/.config/niri/config.kdl && \
    for f in /tmp/dms/core/internal/config/embedded/niri-*.kdl; do \
        name="$(basename "$f")"; \
        name="${name#niri-}"; \
        install -Dm644 "$f" "/etc/skel/.config/niri/dms/$name"; \
    done && \
    rm -rf /tmp/dms

### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.
RUN --mount=type=bind,from=buildctx,source=/ctx,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint

