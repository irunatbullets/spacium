# Experiment: legacy NVIDIA variant for Maxwell (GTX 950M)

Goal (from `future.md`): a fourth variant with the last proprietary NVIDIA driver
that still supports the GTX 950M.

## What this branch does

Adds a `nvidia-legacy` entry to the stable build matrix, producing
`spacium-nvidia-legacy` from `ghcr.io/ublue-os/bazzite-gnome-nvidia:stable` (the
proprietary driver image).

## Why the proprietary driver

- The GTX 950M is Maxwell (GM107). The open kernel modules (`nvidia-open`, used by
  `spacium-nvidia`) only support Turing and newer.
- Maxwell therefore needs the proprietary driver, which is what the
  `bazzite-gnome-nvidia` base provides.
- This is the same base the `nouveau` variant currently uses. The naming is
  confusing and should be cleaned up: `nouveau` is not Nouveau.

## Still to verify on the laptop

1. Which driver version the current base actually ships:

   ```bash
   nvidia-smi --query-gpu=name,driver_version --format=csv
   ```

2. Whether that driver still supports Maxwell. NVIDIA announced a driver branch
   (580.x at the time of writing) as the last for Maxwell/Pascal/Volta. If the
   current base is newer, pin the last Bazzite tag that shipped the supporting
   driver, or build a custom akmods image.

3. Optimus behaviour: the dGPU is not driving the display. Check PRIME offload,
   `supergfxctl` if needed, and whether HDMI is wired to the iGPU.

4. `nvidia_drm.modeset=1` and suspend/resume under niri.

## Notes

- If the current base already works, this variant is mostly a naming exercise;
  the real work is deciding the final names (`nvidia-open`, `nvidia`,
  `nouveau`).
- Duplicating the `nouveau` base means two identical images until the driver
  version is pinned. That is expected for this experiment.
