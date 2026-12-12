# System integration

Files: `build_files/build.sh`, `system_files/etc/greetd/config.toml`,
`system_files/usr/lib/systemd/user/`, `build_files/configs/niri-portals.conf`

## S1 (Informational) - Greeter cache directory ownership

Status: the greeter works as configured in practice, so no change is recommended
right now. This is kept as a debugging note in case cache-related errors appear.

`build.sh` creates the cache directory as root:

```bash
mkdir -p /var/cache/dms-greeter
```

and `greetd` runs the greeter as user `greeter` (uid 767):

```toml
command = "/usr/bin/dms-greeter --command niri --cache-dir /var/cache/dms-greeter"
user = "greeter"
```

`mkdir -p` as root gives `0755 root:root`. Since the greeter works, it presumably
only reads from the cache (or writes elsewhere), and the README's
`dms greeter sync` runs with sudo. If cache errors ever show up, the fix would be:

```bash
install -d -o greeter -g greeter -m 0755 /var/cache/dms-greeter
```

Related checks, only if the greeter ever misbehaves:

- The `greetd` config comment notes that a graphical greeter may need the `video`
  group. `greeter` is not added to any supplementary groups today.
- After boot, `id greeter` should show uid/gid 767 and the expected primary group.

## S2 (Medium) - Rootful `podman.socket` enabled system-wide

```bash
systemctl enable podman.socket
```

This exposes the rootful Podman API (equivalent to root access) on the system for
every boot. Unless something in the image specifically needs it (a quadlet running
as root, `bootc` tooling, etc.), consider dropping it. Most desktop use cases only
need the *user* socket:

```bash
systemctl --user enable --now podman.socket
```

If it must stay, document why and restrict access to a dedicated group.

## S3 (Medium) - User units are enabled twice / no `[Install]`

`build.sh`:

```bash
mkdir -p /usr/lib/systemd/user/graphical-session.target.wants
ln -s /usr/lib/systemd/user/spacium.service \
    /usr/lib/systemd/user/graphical-session.target.wants/spacium.service
ln -s /usr/lib/systemd/user/dsearch.service \
    /usr/lib/systemd/user/graphical-session.target.wants/dsearch.service
```

while `dsearch.service.d/override.conf` already sets
`WantedBy=graphical-session.target`, and `spacium.service` has no `[Install]`
section at all.

Suggested simplification - add to `spacium.service`:

```ini
[Install]
WantedBy=graphical-session.target
```

then replace both symlinks with:

```bash
systemctl --global enable spacium.service dsearch.service
```

This is one mechanism instead of two and makes the intent obvious. Consider also
adding `After=graphical-session.target` (and `PartOf=` if the service should stop
with the session) to `spacium.service`.

## S4 (Low) - Portal configuration coverage

`niri-portals.conf` sets:

```ini
[preferred]
default=gnome;gtk;
org.freedesktop.impl.portal.Access=gtk;
org.freedesktop.impl.portal.Notification=gtk;
org.freedesktop.impl.portal.FileChooser=gtk;
org.freedesktop.impl.portal.Secret=gnome-keyring;
```

It is worth testing ScreenCast, Screenshot, GlobalShortcuts and Inhibit under niri
and adding explicit `org.freedesktop.impl.portal.*=` entries if the default
selection picks a backend that does not work. Keep the README's file-chooser
override instructions in sync if you change the defaults.

## S5 (Medium) - Signing exists, verification does not

The workflow signs images with Cosign on the default branch, and `cosign.pub` is
committed. But:

- The README does not show users how to verify an image.
- The public key is not shipped inside the image, and there is no
  `/etc/containers/policy.json` entry for it. `image-info.json` uses the
  `ostree-image-signed:` transport, which implies signature-aware updates.
- Images built from the `testing` branch are **not** signed (the signing steps are
  gated on the default branch), which should be documented if testing images are
  handed out.

Suggestions:

1. Install the key in the image, e.g. `/etc/pki/containers/spacium.pub`, and add a
   policy entry (or document how users install it themselves).
2. Add a README section:

   ```bash
   cosign verify --key cosign.pub ghcr.io/irunatbullets/spacium:latest
   ```

3. If updates are expected to be signature-verified, test `bootc upgrade` with the
   policy in place before advertising it.

## What is already good

- `greetd` replaces GDM cleanly.
- The `sysusers.d` fragment keeps the greeter account declarative.
- `spacium.service` is a small, readable oneshot with a stamp file and a timestamped
  backup of the previous Niri config.
- The Niri config is copied from `/etc/skel`, so per-user overrides stay possible.
