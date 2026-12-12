# Session journal

Newest entries first. Each entry records the date/time and the state of the
repository so work can resume with full context.

---

## 2026-12-12 13:24 CET - rebooting into `spacium-experimental`

**Where:** `/var/home/murray/github/spacium`, branch `experimental`.

### What happened this session

1. **Audit** - reviewed the whole repo and wrote the findings to `docs/`
   (`README.md`, `build-and-reproducibility.md`, `system-integration.md`,
   `ci-and-tooling.md`, `repo-hygiene.md`).
2. **Maintenance fixes** - implemented most audit findings:
   - ISO: `disk_config/iso.toml` (renamed from `iso-gnome.toml`) now installs
     Spacium instead of the ublue template, with the Anaconda modules needed to
     pull the image. The unused KDE ISO config was removed.
   - `IMAGE_NAME` / `IMAGE_VARIANT` / `IMAGE_REGISTRY` are real build args
     (variant `image-info.json` was wrong before).
   - Installed package versions are recorded in
     `/usr/share/spacium/package-versions.txt`.
   - User units enabled via `systemctl --global enable`; `spacium.service` has
     `[Install]`.
   - Removed the system-wide rootful `podman.socket`.
   - Added explicit ScreenCast/Screenshot portal entries.
   - Cosign public key ships at `/etc/pki/containers/spacium.pub`; README has
     verification instructions.
   - Justfile fixes (`spawn-vm` arguments, quoting, typos, `clean`), Dependabot
     removed (Renovate kept), ArtifactHub placeholder removed.
3. **Reversals per preference** - base images and DMS stay *unpinned* (updates
   flow in), and there is no weekly rebuild. Builds happen on repo changes or a
   new Bazzite base digest.
4. **Branch model** - `experimental` was created, pushed, and `maintenance`
   deleted. `main` is untouched at `f722bda`.
5. **Experimental CI** - pushes to `experimental` build only
   `spacium-experimental`; scheduled runs rebuild it from the experimental branch
   when a new Bazzite base appears. See `docs/branches.md` and
   `docs/experimental-branches.md`.
6. **Review branches** (all off `experimental`):
   - `experimental-one-image` - squash experiment
   - `experimental-branding` - os-release rebrand
   - `experimental-gnome-free` - remove GNOME
   - `experimental-legacy-nvidia` - naming cleanup + `spacium-legacy`
7. **NVIDIA naming decision** - `spacium` (default), `spacium-nvidia-open`
   (alias `spacium-nvidia`), `spacium-legacy` (proprietary). `spacium-nouveau`
   is retired because it actually contained the proprietary driver. Implemented
   on `experimental-legacy-nvidia` (latest `bazzite-gnome-nvidia` base, digest
   key `legacy`, README/docs updated).

### Branch state at this entry

| Branch | HEAD | Notes |
|---|---|---|
| `main` | `f722bda` | untouched, still tracks origin/main |
| `experimental` | `1d93fe1` | pushed; this journal commit will be one ahead |
| `experimental-one-image` | `c729cb6` | local only, 1 behind experimental |
| `experimental-branding` | `df1ad41` | local only, 1 behind experimental |
| `experimental-gnome-free` | `dd0806a` | local only, 1 behind experimental |
| `experimental-legacy-nvidia` | `af53b93` | local only, 2 commits ahead of experimental |

Sync a review branch with `git switch <branch> && git merge experimental`.

### Next steps when back

- [ ] Check the GitHub Actions run for the `experimental` push and this journal
      commit.
- [ ] Boot the experimental image; smoke-test greeter, niri, DMS, portals,
      file chooser, keyring.
- [ ] Build one ISO (`just build-iso`) and install it in a VM.
- [ ] Test `experimental-gnome-free` in a VM (polkit agent, portals, keyring).
- [ ] On the GTX 950M laptop: build `spacium-legacy` and check
      `nvidia-smi --query-gpu=name,driver_version --format=csv`. If the current
      driver dropped Maxwell, decide between pinning an old base or building the
      580 driver as an akmod.
- [ ] Consider a `just build-variant legacy` recipe - experimental pushes do not
      build the legacy variant, so it currently cannot be tested from CI alone.
- [ ] Merge review branches into `experimental` one at a time, then promote to
      `main`.

### Useful commands

```bash
git log --oneline --graph --decorate --all
git branch -vv
git diff experimental..experimental-legacy-nvidia
just --list
```

**Unpushed at this entry:** this journal commit. The review branches are also
local only.
