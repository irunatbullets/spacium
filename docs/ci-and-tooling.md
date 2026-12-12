# CI workflow, Justfile and disk configs

Files: `.github/workflows/update-image.yml`, `Justfile`, `disk_config/`

## C1 (Medium) - The `force` input cannot do its job

Intent: allow a build when it would not trigger normally.

The `build_push` job condition:

```yaml
if: |
  always() &&
  (
    github.event_name != 'schedule' ||
    needs.check_base_images.outputs.changed == 'true' ||
    github.event.inputs.force == 'true'
  )
```

The only path that normally *skips* a build is the schedule, and scheduled runs
cannot receive workflow inputs - so `force` can never be set when it is needed.
Manual dispatch already builds unconditionally because the first clause
(`event != 'schedule'`) is true, so `force` is redundant there. In short: the
input currently has no effect in any situation.

Options:

1. **Keep "Run workflow always builds"** (current behaviour) and remove the
   `force` input - the dispatch itself is the force.
2. **Make the input meaningful** by gating dispatch on it:

   ```yaml
   if: |
     always() &&
     (
       (github.event_name != 'schedule' && github.event_name != 'workflow_dispatch') ||
       needs.check_base_images.outputs.changed == 'true' ||
       inputs.force
     )
   ```

   Then a dispatch without `force` behaves like the schedule (build only on a
   base change), and `force` does what the name says. Note this changes the
   current dispatch behaviour.
3. If you need to force a *scheduled* rebuild, inputs cannot help; use a
   repository variable checked by the schedule, or simply rebuild weekly (C2).

## C2 (Declined) - Scheduled rebuilds miss COPR updates

Decision: no weekly rebuild. The image should only build when the repository
changes or Bazzite publishes a new base; niri/DMS updates will be picked up on the
next such build.

The trade-off: the daily schedule only builds when one of the three base image
digests changed, so COPR-only updates (`dms`, `dux-*`, `niri`, ...) wait until the
next repository change or Bazzite release. A weekly unconditional rebuild would
fix that but is not wanted.

## C3 (High) - `disk_config/iso.toml` does not exist

`Justfile` references it in three recipes:

```just
build-iso   ... (_build-bib target_image tag "iso" "disk_config/iso.toml")
rebuild-iso ... (_rebuild-bib target_image tag "iso" "disk_config/iso.toml")
run-vm-iso  ... (_run-vm target_image tag "iso" "disk_config/iso.toml")
```

but only `disk_config/iso-gnome.toml` and `disk_config/iso-kde.toml` exist. Either
add an `iso.toml` or point the recipes at the GNOME config (make it a parameter so
both ISOs can be built). Note that `_run-vm` does not actually use its `$config`
argument, so only `build-iso`/`rebuild-iso` are affected by the missing file.

## C4 (High) - ISO kickstart installs the ublue template image

Both `disk_config/iso-gnome.toml` and `disk_config/iso-kde.toml` contain:

```toml
[customizations.installer.kickstart]
contents = """
%post
bootc switch --mutate-in-place --transport registry ghcr.io/ublue-os/image-template:latest
%end
"""
```

This switches the freshly installed system to `ghcr.io/ublue-os/image-template`,
not to Spacium. An ISO built from these configs would not contain your image.
Replace it with the Spacium ref (and the right variant, if ISO installs should
offer Nvidia/Nouveau):

```text
bootc switch --mutate-in-place --transport registry ghcr.io/irunatbullets/spacium:latest
```

Also consider whether `--mutate-in-place` is what you want here; verify the
resulting deployment in a VM.

## C5 (Resolved on `experimental-legacy-nvidia`) - NVIDIA variant naming

Decision: never change the meaning of an existing tag; add names instead.

- `spacium` - default (AMD/Intel, nouveau for old NVIDIA).
- `spacium-nvidia` - documented name for modern Nvidia (open kernel modules,
  Turing+); `spacium-nvidia-open` is a silent alias of the same image, kept
  for Bazzite-name parity. Users should not need to know the distinction.
- `spacium-legacy` - proprietary driver variant, built from the latest
  `bazzite-gnome-nvidia` base.
- `spacium-nouveau` - kept as a silent compatibility alias of
  `spacium-legacy`, so existing installs keep updating. Despite the name it
  contains the proprietary driver, not Nouveau.

The digest key for the proprietary base is now `legacy` (was `nouveau`).

## J1 (Medium) - `spawn-vm` passes the wrong arguments

```just
spawn-vm rebuild="0" type="qcow2" ram="6G":
    ...
    [ "{{ rebuild }}" -eq 1 ] && echo "Rebuilding the ISO" && just build-vm {{ rebuild }} {{ type }}
```

`build-vm` is an alias for `build-qcow2`, whose arguments are
`$target_image $tag`. This call passes `0`/`1` as the image name and the type as
the tag. It also says "ISO" for every type.

Suggested:

```just
if [ "{{ rebuild }}" -eq 1 ]; then
    echo "Rebuilding the {{ type }} image"
    just "build-{{ type }}"
fi
```

## J2 (Low) - Justfile polish

- Typos: "Virtal Machine" (several recipe groups), "deafult", "reootful".
- `_build-bib` uses unquoted paths in volume arguments:

  ```just
  -v $(pwd)/${config}:/config.toml:ro \
  -v $BUILDTMP:/output \
  ```

  These break if the repository path contains spaces. Quote them
  (`-v "$(pwd)/${config}:/config.toml:ro"`).
- `--rootfs=btrfs` is hard-coded; fine if intentional, but it is worth a comment
  since it must match the disk config/filesystem.
- `clean` touches `_build` so the `find *_build*` glob always matches. It works,
  but an explicit list of paths (`_build*`, `output/`, ...) would be less
  surprising than a wildcard delete.
- `_run-vm` takes `$config` but never uses it.

## What is already good

- Base update detection is digest-based rather than tag-based.
- Builds are concurrency-limited and cancelled when superseded.
- Signing is gated correctly to the default branch.
- The Justfile has a VM workflow for qcow2/raw/ISO and both `shellcheck` and
  `shfmt` targets.
