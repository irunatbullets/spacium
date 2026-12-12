# Spacium improvement notes

An audit of the Spacium bootc image repository (based on `bazzite-gnome`).
The original audit was written against `main`; the fixes have since landed on
`main`/`experimental` (the former `maintenance` branch was merged and deleted).

> **Status:** most items below are fixed on `main`/`experimental`.
> S1 (greeter cache) and R4 (empty `dms/*.kdl` files) were reviewed and are
> intentional. B2, B4 and C2 were deliberately left as they are: the image should
> follow DMS/niri/Bazzite updates and only rebuild when the repository changes or
> Bazzite publishes a new base. C5 (variant naming) is decided on
> `testing`/`experimental-legacy-nvidia` (see Current state) and pending
> promotion to `main`.
> B3 is partially addressed by recording installed package versions at build time.

## Current state

- `main` and `experimental` are in sync; the audit fixes and the checked-in
  CI matrix files (`.github/matrix/*.json`) are the current baseline.
- Published from `main` today: `spacium`, `spacium-nvidia` (open modules),
  `spacium-nouveau` (proprietary base, despite the name).
- Intended next promotion (`testing` / `experimental-legacy-nvidia`):
  `spacium`, `spacium-nvidia-open` (alias `spacium-nvidia`), `spacium-legacy`
  (silent alias `spacium-nouveau`).
- Review branches (`experimental-branding`, `experimental-gnome-free`,
  `experimental-legacy-nvidia`) are rebased onto `experimental`. Their
  topic docs (`branding.md`, `gnome-free.md`, `legacy-nvidia.md`) live on
  those branches until promotion — that is expected, not drift.
- [journal.md](journal.md) is a dated history snapshot. Trust this section
  and `branches.md` for current state, not the journal's hashes.

## Documents

| Document | Covers |
|---|---|
| [build-and-reproducibility.md](build-and-reproducibility.md) | `Containerfile`, `build_files/build.sh`, base-image pinning, COPRs, the DMS clone |
| [system-integration.md](system-integration.md) | greetd/DMS greeter, systemd user units, portals, podman socket, signing |
| [ci-and-tooling.md](ci-and-tooling.md) | GitHub Actions workflow, `Justfile`, `disk_config/` |
| [repo-hygiene.md](repo-hygiene.md) | `.gitignore`, README, ArtifactHub metadata, update bots |
| [future.md](future.md) | Longer-term goals: single-layer feel, branding, GNOME-free variant, legacy NVIDIA variant |
| [branches.md](branches.md) | Branch/image model (`main`, `testing`, `experimental`) and base image pull sharing |
| [experimental-branches.md](experimental-branches.md) | Map of the experimental review branches and the git commands to inspect them |
| [journal.md](journal.md) | Dated session journal for resuming work with full context |

## Priority summary

**High** - likely broken behaviour or something that should be fixed soon.

| ID | Finding |
|---|---|
| C3 | `Justfile` references `disk_config/iso.toml`, which does not exist; ISO recipes are broken. |
| C4 | Both ISO configs switch the installed system to `ghcr.io/ublue-os/image-template`, not Spacium. |
| B1 | Variant images (`spacium-nvidia`, `spacium-nouveau`) embed `image-info.json` saying they are plain `spacium`, pointing at the wrong ref. |

**Medium** - reproducibility, security, or maintainability.

| ID | Finding |
|---|---|
| B2 | The DMS config is cloned from an unpinned upstream branch at build time. |
| B3 | COPR repos and `-git` packages are unpinned, so builds are not reproducible. |
| B4 | Base images are tracked by digest but built from the floating `:stable` tag. |
| S2 | Rootful `podman.socket` is enabled system-wide. |
| S3 | User units are enabled twice (drop-in plus manual symlink); `spacium.service` has no `[Install]`. |
| S4 | Portal config may be incomplete for niri (screencast/screenshot). |
| S5 | Images are signed, but verification (and shipping the key/policy) is not documented. |
| C1 | The `force` input cannot do its job: dispatch already builds unconditionally, and the schedule path cannot receive inputs. |
| C2 | Scheduled rebuilds only happen when the base digest changes, so COPR package updates are missed. |
| C5 | The `nouveau` variant is built from `bazzite-gnome-nvidia`; verify the naming is accurate. |
| J1 | `spawn-vm` passes the wrong arguments to `build-vm`. |

**Low** - polish.

| ID | Finding |
|---|---|
| B5 | `SHA_HEAD_SHORT` is passed by `Justfile` but never declared or used in the `Containerfile`. |
| J2 | `Justfile` typos and unquoted paths. |
| R1 | `docs/` is git-ignored, so these documents will not be committed. |
| R2 | `artifacthub-repo.yml` still contains placeholder values. |
| R3 | Both Dependabot and Renovate are configured for GitHub Actions. |
| R5 | README lacks local build/verification instructions; the license link may be broken. |

## Reviewed - intentional behaviour, no action

| ID | Note |
|---|---|
| S1 | Greeter cache ownership: the greeter works as configured in practice, so this is only a debugging note if cache errors ever appear. |
| R4 | The empty `dms/*.kdl` files are deliberate placeholders that prevent dotfile issues later. |
| B2 | DMS config follows upstream: niri/DMS updates should flow into new builds, so the clone is not pinned. |
| B4 | Base images stay on `:stable`; the digest file is only used to detect new Bazzite releases. |
| C2 | No weekly rebuild: builds happen on repository changes or a new Bazzite base. |
