# Repository hygiene and documentation

Files: `.gitignore`, `README.md`, `artifacthub-repo.yml`, `.github/dependabot.yml`,
`.github/renovate.json5`, `system_files/etc/skel/.config/niri/dms/`

## R1 (Low, decide) - `docs/` is git-ignored

`.gitignore` currently contains:

```gitignore
docs/
```

This means anything written under `docs/` (including these notes) will never be
committed or shared. If that is intentional (private notes), no action needed.
If the docs should be part of the repository, remove that line or narrow it, e.g.:

```gitignore
docs/private/
```

## R2 (Low) - ArtifactHub metadata is still a template

`artifacthub-repo.yml`:

```yaml
repositoryID: my-custom-id-here # Fill in with your own credentials
owners:
  - name: My Name
    email: my_email@email.com
```

Either fill in the real repository ID/owner or delete the file - a placeholder
will not index the image correctly.

## R3 (Low) - Two dependency bots for the same ecosystem

Both `.github/dependabot.yml` and `.github/renovate.json5` manage GitHub Actions.
They will open competing PRs and can fight over the same pins. Pick one:

- Keep Renovate (the config already has package rules), delete `dependabot.yml`, or
- Keep Dependabot and remove `renovate.json5`.

Note that the Renovate config disables container digest/pin updates inside
workflow files; if you adopt digest pinning for base images (see B4), make sure
the bot that updates them is the one you actually keep.

## R4 (No action) - Empty placeholder `dms/*.kdl` files are intentional

These are tracked but empty:

```
system_files/etc/skel/.config/niri/dms/cursor.kdl
system_files/etc/skel/.config/niri/dms/outputs.kdl
system_files/etc/skel/.config/niri/dms/windowrules.kdl
```

They are deliberate placeholders that prevent dotfile issues later, so they
should stay. The only suggestion is to write the reason down while it is still
known - a one-line comment in the README or next to the files would save
future-you from re-investigating. For reference: the `Containerfile` overwrites
them only when upstream DMS has files with matching names
(`niri-cursor.kdl` -> `cursor.kdl`, etc.), so if DMS renames something the empty
file silently survives.

## R5 (Low) - README gaps

- **No local build instructions.** Add a short section covering prerequisites
  (`podman`, `just`, `qemu`/`systemd-vmspawn` for VMs) and the basic commands:

  ```bash
  just build                 # container image
  just build-qcow2           # bootable VM image
  just run-vm-qcow2          # boot it
  ```

- **No signature verification.** See S5; a `cosign verify` snippet would fit next
  to the installation commands.
- **License link may be broken.** The README links to the font license with
  percent-encoded decomposed kana (`...%E3%82%B3%E3%82%99...`), while the file on
  disk uses precomposed `ゴ`. Safer to use a relative link:

  ```markdown
  [SIL Open Font License, Version 1.1](assets/licenses/FZゴンタかな-OFL-1.1.md)
  ```

- The Nvidia/Nouveau variant descriptions should be updated together with C5.
- The README says the login process backs up and replaces Niri config; it might
  be worth naming the backup path pattern
  (`~/.config/niri.pre-spacium-backup.YYYYMMDD-HHMMSS`) and how to restore it.

## Other small things

- `acl` is installed in `build.sh` but nothing in this repository uses `setfacl`.
  Remove it unless another package needs it.
- `cosign.pub` lives in the repo root. That is fine, but point to it from the
  README (see S5).
- `assets/spacium.svg` is referenced by the README; keep `assets/` in the
  workflow's `paths-ignore` in mind if you ever want README-only changes to
  rebuild (currently they do not, which is correct).
