# Experiment: legacy NVIDIA variant (Maxwell / GTX 950M)

Goal (from `future.md`): a variant with the proprietary NVIDIA driver for the
GTX 950M, built from the latest Bazzite base.

## What this branch does

- Keeps `spacium-nouveau` as a silent compatibility alias of `spacium-legacy`
  (same proprietary image), so existing installs keep updating.
- Adds `spacium-legacy`, built from `ghcr.io/ublue-os/bazzite-gnome-nvidia:stable`
  (the latest proprietary Bazzite base).
- Keeps `spacium-nvidia` as a published alias of `spacium-nvidia-open`
  (the open kernel modules image).
- Renames the base digest key from `nouveau` to `legacy`.

Final variant set:

| Image | Driver | Hardware |
|---|---|---|
| `spacium` | AMD/Intel (nouveau for old NVIDIA) | default |
| `spacium-nvidia-open` (+ alias `spacium-nvidia`) | NVIDIA open kernel modules | Turing and newer |
| `spacium-legacy` (+ silent alias `spacium-nouveau`) | NVIDIA proprietary driver | Maxwell/Pascal/Volta (GTX 950M) |

## How hard is "legacy on latest Bazzite"?

The build configuration is easy - it is the same `bazzite-gnome-nvidia` base as
before, just named correctly. The uncertain part is whether the **current**
proprietary driver still supports Maxwell:

- Maxwell cannot use `nvidia-open` at all (open modules start at Turing), so the
  proprietary driver is mandatory.
- NVIDIA announced a driver branch (580.x at the time of writing) as the last
  supporting Maxwell/Pascal/Volta. If Bazzite's current base is newer, the image
  will build but may not drive the GTX 950M.
- Nouveau did not work on the 950M under Spacium, so it is not a practical
  fallback for that laptop.

If the current driver no longer supports Maxwell, the options are:

1. Pin an older Bazzite base - loses kernel/security updates (not "latest").
2. Build the last supporting driver as an akmod against the current kernel -
   more maintenance, but stays on the latest base.
3. Accept nouveau / a different distro on the laptop.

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
