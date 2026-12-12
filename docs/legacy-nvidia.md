# Experiment: legacy NVIDIA variant (Maxwell / Pascal / Volta)

Goal (from `future.md`): `spacium-legacy` should track the latest Bazzite GNOME
legacy image while using the last proprietary NVIDIA driver that supports old
GPUs (Maxwell/Pascal/Volta - roughly GTX 10-series and below, including the
GTX 950M).

## What this branch does

- Keeps `spacium-nouveau` as a silent compatibility alias of `spacium-legacy`
  (same proprietary image), so existing installs keep updating.
- Adds `spacium-legacy`, built from `ghcr.io/ublue-os/bazzite-gnome-nvidia:stable`.
  In Bazzite's current naming this is the legacy NVIDIA image: Maxwell/Pascal/
  Volta with the NVIDIA LTS 580 driver. It is not the plain AMD/Intel
  `bazzite-gnome` kernel image.
- Also publishes `spacium-nvidia-open` as a silent alias of `spacium-nvidia`
  (same modern/open image), for Bazzite-name parity.
- Renames the base digest key from `nouveau` to `legacy`.

Final variant set:

| Image | Driver | Hardware |
|---|---|---|
| `spacium` | AMD/Intel (nouveau for old NVIDIA) | default |
| `spacium-nvidia` (+ silent alias `spacium-nvidia-open`) | NVIDIA open kernel modules, documented simply as Nvidia | Turing and newer |
| `spacium-legacy` (+ silent alias `spacium-nouveau`) | NVIDIA LTS 580 proprietary driver | Maxwell/Pascal/Volta (GTX 900/10 series, GTX 950M) |

## Why this base matches the goal

Bazzite's current image chart maps `-nvidia` to legacy NVIDIA GPUs and
`-nvidia-open` to newer NVIDIA GPUs. The legacy images are intended for
Maxwell, Pascal and Volta cards, including the GTX 900 and 10 series.

The 580 branch is the last NVIDIA series supporting Maxwell/Pascal/Volta.
Bazzite's 45.x stable releases list `Nvidia LTS 580.196.x-1` separately from
`Nvidia Open 620.x`. The legacy images also use an LTS kernel (6.18.x-ogc)
rather than the newest mainline kernel in the plain image, because the frozen
580 driver cannot keep tracking mainline kernel bumps forever. In practical
terms, `spacium-legacy` gets the latest Bazzite legacy userland plus the LTS
kernel and the last supporting driver.

Maxwell cannot use `nvidia-open` at all (open modules start at Turing), so the
proprietary LTS driver is mandatory for the GTX 950M. Nouveau did not work on
that laptop under Spacium, so it is not a practical fallback there.

If Bazzite ever drops the legacy image, the fallbacks would be to pin the last
legacy base or build the 580 driver as a custom akmod. Until then, verification
is still just booting it on the laptop and checking `nvidia-smi`.

## PRIME offload (Optimus laptops)

The iGPU drives the display under niri; the NVIDIA dGPU only wakes for apps
launched through the wrapper. Do not force the dGPU globally — browsers and
desktop apps would drain battery and run hot for no benefit.

```bash
spacium-offload glxinfo | grep "OpenGL renderer"   # expect NVIDIA GeForce GTX 950M
spacium-offload <any-command>
```

Steam games (per-game launch options):

```text
spacium-offload %command%
```

## To verify on the laptop

```bash
nvidia-smi --query-gpu=name,driver_version --format=csv
lspci -nn | grep -i vga
niri --version
```

Check that the driver lists the GTX 950M as supported, that niri starts on the
proprietary driver (`nvidia_drm.modeset=1`), and that PRIME offload works - the
dGPU is not driving the display on this Optimus laptop. Also test suspend/resume
and HDMI (often wired to the iGPU).
