# Future directions

Things to work towards. Nothing here is implemented; each section lists what is
possible, the trade-offs, and open questions to research.

Status legend: `idea` - not started, `research` - needs facts first, `planned` -
approach agreed.

## 1. "Make Spacium feel like one image" - hide the base layer

**Status: research**

Two different problems are mixed here; they need different fixes.

### 1a. Layer presentation

OCI images are additive layers: Spacium is `bazzite-gnome` plus your layers, and a
pull will always fetch the base layers too. The only way to stop showing a
separate "your additions" layer is to squash the final image:

```bash
buildah bud --squash ...   # or podman build --squash-all
```

- Result: one layer, presented as the Spacium image.
- Trade-offs: loses layer sharing between the three variants and across updates,
  so pulls get bigger and slower; provenance becomes harder to inspect; base
  updates still require a full rebuild.
- The base image's *contents* cannot be removed this way. Squashing changes
  presentation, not provenance. A truly Bazzite-free image means rebasing on a
  different base (see section 3).
- The pull progress itself cannot be hidden completely - one squashed layer will
  still be displayed while pulling.

### 1b. Identity / status output

If the complaint is `bootc status`, `rpm-ostree status` or system info showing
Bazzite, that is metadata, not layers - see section 2. Also make sure packages are
baked into the image rather than layered at runtime with `rpm-ostree install`,
since runtime layers show up as extra deployments/layers.

## 2. Replace Bazzite branding, keep internal naming

**Status: idea**

Goal: the OS reports itself as Spacium, while packages, repos and compatibility
IDs that tooling depends on stay Bazzite/ublue-shaped.

Candidate files to own:

- `/usr/lib/os-release` - edit this, leave `/etc/os-release` as the symlink (do
  not write `/etc/os-release` directly; it is mutable state on bootc systems).
- `/etc/issue`, `/etc/issue.net`, `/etc/motd`
- `/usr/share/ublue-os/image-info.json` - already customized
- `/etc/ublue-os/` and `/usr/share/ublue-os/` branding files
- boot loader entry text (comes from os-release), Plymouth theme
- `fastfetch`/`neofetch` config if present

Sketch:

```ini
NAME="Spacium"
PRETTY_NAME="Spacium"
ID=spacium
ID_LIKE="fedora"
VARIANT="Spacium"
VARIANT_ID=spacium
HOME_URL="https://github.com/irunatbullets/spacium"
```

Open questions:

- Which scripts read `ID=bazzite`, `ID=ublue-os` or `VARIANT_ID=bazzite`? Check
  `ujust`, ublue scripts, `brew`, rpmfusion setup, NVIDIA/akmods scripts before
  changing IDs.
- Keep `ID_LIKE=fedora` (and probably the Bazzite repo names) so package
  installation and updates keep working. "Keep Bazzite naming for important
  things" likely means exactly this: user-facing strings change, machine-facing
  IDs stay until proven safe.
- What does `hostnamectl`, `bootc status`, `ujust` and the boot menu show after
  the change? Test on a VM.

## 3. GNOME-free variant (DMS + niri only)

**Status: research**

Goal: no GNOME Shell, no GDM, no Nautilus dependency - just niri, DMS, greetd and
the minimum supporting services.

Approaches:

1. **Remove GNOME from `bazzite-gnome`** - `dnf5 remove gnome-shell gdm
   gnome-session ...` and keep the libraries still needed. Fastest to try, but
   dependency cascades and leftovers are likely.
2. **Start from a KDE Bazzite and remove Plasma** - similar cascade problem.
3. **Start from a minimal ublue/bootc base** and add the Bazzite gaming packages
   and repos you actually need - cleanest long-term, most maintenance.
4. Check whether Bazzite/ublue publishes a base or headless image to build on.

Things GNOME currently provides that must be replaced:

- Login: greetd + `dms-greeter` (already in place)
- Portals: `xdg-desktop-portal-gtk`, a Secret provider (`gnome-keyring`),
  screen-sharing backend for niri (verify what niri supports)
- File manager: Dux Files; drop the Nautilus D-Bus override from `build.sh`
- Polkit agent
- Keyring, settings daemon, Qt/GTK theming, fonts, XDG user dirs, MIME defaults
- Bluetooth/network applets if DMS does not provide them

Acceptance test list: login, audio, Wi-Fi, Bluetooth, screen sharing, file
chooser, keyring unlock, polkit prompts, Steam/gaming, suspend/resume, NVIDIA.

## 4. Legacy NVIDIA variant for the GTX 950M

**Status: research**

The GTX 950M is Maxwell (GM107) and is an Optimus laptop GPU. Notes:

- Maxwell does **not** work with the open kernel modules (`nvidia-open`), which
  start at Turing. This variant needs the proprietary driver.
- NVIDIA has announced that a driver branch (580.x, as understood at the time of
  writing) is the last to support Maxwell/Pascal/Volta. Verify the current status
  before planning - if Bazzite's `-nvidia` image has moved past Maxwell, it will
  not drive this GPU.
- Laptops are hybrid: niri runs on the iGPU, and the dGPU is used via PRIME
  offload. Some laptops route HDMI through the iGPU.

Research steps:

1. On the laptop: `nvidia-smi --query-gpu=name,driver_version --format=csv` and
   `lspci -nn | grep -i vga` to confirm the GPU and current driver.
2. Check Bazzite's current NVIDIA image driver version
   (`skopeo inspect docker://ghcr.io/ublue-os/bazzite-gnome-nvidia:stable`).
3. Check ublue-os/akmods for a legacy branch, or whether you must build and host
   your own akmods for the pinned driver.
4. Confirm niri support for the proprietary driver on Maxwell (kernel modeset,
   GSP firmware is not available on Maxwell).
5. Decide whether `nvidia-prime`/`supergfxctl` is needed for the laptop.

If it works, it is published as `spacium-legacy` (see C5 in
`ci-and-tooling.md`): `spacium` is the default, `spacium-nvidia` (silent alias
`spacium-nvidia-open`) covers Turing+, and `spacium-legacy` covers the proprietary
driver for Maxwell/Pascal/Volta.

## Cross-cutting notes

- Branding (section 2) is low-risk and can be done first.
- The GNOME-free variant (section 3) is the biggest change and affects portals,
  file management and polkit.
- The legacy NVIDIA variant (section 4) is hardware-specific and can only be
  fully tested on the laptop.
- Keep a decision log here as each item moves from `research` to `planned`.
