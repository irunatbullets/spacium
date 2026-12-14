#!/bin/bash
set -ouex pipefail

IMAGE_NAME="${IMAGE_NAME:-spacium}"
IMAGE_VARIANT="${IMAGE_VARIANT:-}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
IMAGE_REGISTRY="${IMAGE_REGISTRY:-ghcr.io/irunatbullets}"

if [ -z "$IMAGE_VARIANT" ]; then
  FULL_NAME="$IMAGE_NAME"
else
  FULL_NAME="${IMAGE_NAME}-${IMAGE_VARIANT}"
fi

IMAGE_REF="ostree-image-signed:docker://${IMAGE_REGISTRY}/${FULL_NAME}"

dnf5 -y copr enable irunatbullets/spacium-extras
dnf5 -y copr enable duxlabs/dms
dnf5 -y copr enable duxlabs/dux-repo

dnf5 -y install \
    acl \
    bluetui \
    cliphist \
    cava \
    dux-calendar-git \
    dux-search \
    dux-gop \
    dux-files \
    dms \
    dux-greeter \
    greetd \
    ghostty \
    material-symbols-fonts \
    matugen \
    niri \
    qt6-qt5compat \
    qt6-qtimageformats \
    qt6-qtmultimedia \
    qt6-qtsvg \
    dux-qt-base \
    tmux \
    wl-clipboard \
    xwayland-satellite

# Record the exact package versions baked into the image. COPR packages are not
# pinned at install time, so this makes it possible to inspect (and rebuild) an
# existing image later.
mkdir -p /usr/share/spacium
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort \
    > /usr/share/spacium/package-versions.txt

# Make Nautilus the default D-Bus file manager.
# This takes precedence over the conflicting Dux Files registration
# in /usr/share/dbus-1/services/.
mkdir -p /usr/local/share/dbus-1/services

cat > /usr/local/share/dbus-1/services/org.freedesktop.FileManager1.service <<'EOF'
[D-BUS Service]
Name=org.freedesktop.FileManager1
Exec=/usr/bin/nautilus --gapplication-service
EOF

chmod 0644 /usr/local/share/dbus-1/services/org.freedesktop.FileManager1.service

dnf5 -y copr disable irunatbullets/spacium-extras
dnf5 -y copr disable duxlabs/dms
dnf5 -y copr disable duxlabs/dux-repo

systemctl --global enable dms

# oo7-daemon ships in the base image but disabled, leaving no Secret
# Service provider (org.freedesktop.secrets) for apps like Ente Auth.
systemctl --global enable oo7-daemon.service

systemctl disable gdm
systemctl enable greetd

mkdir -p /var/cache/dms-greeter

tee /usr/lib/sysusers.d/greeter.conf > /dev/null <<'EOF'
g greeter 767
u greeter 767 "greetd greeter" /var/lib/greeter
EOF

mkdir -p /var/lib/greeter
chown 767:767 /var/lib/greeter

systemctl --global enable spacium.service dsearch.service

jq \
  --arg name "$FULL_NAME" \
  --arg ref "$IMAGE_REF" \
  --arg tag "$IMAGE_TAG" \
  '
  .["image-name"]=$name |
  .["image-ref"]=$ref |
  .["image-tag"]=$tag
  ' \
  /usr/share/ublue-os/image-info.json \
  > /tmp/image-info.json && mv /tmp/image-info.json /usr/share/ublue-os/image-info.json

install -Dm644 /ctx/configs/niri-portals.conf \
    /usr/share/xdg-desktop-portal/niri-portals.conf
