# Experimental branch map

Snapshot of the experimental workflow so it can be recovered if the branches
get lost. Branch names are `experimental-<topic>` rather than
`experimental/<topic>` because Git cannot have both `experimental` and
`experimental/...` refs.

## Branches

| Branch | Purpose | Status |
|---|---|---|
| `experimental` | Integration branch. Pushes here build only `spacium-experimental`. | hub |
| `experimental-one-image` | Squash Spacium's layers into one (`--squash`) - see `one-image.md` | review |
| `experimental-branding` | Rebrand user-facing `os-release` fields while keeping machine IDs - see `branding.md` | review |
| `experimental-gnome-free` | Strip GNOME and keep niri/DMS/portals - see `gnome-free.md` | review |
| `experimental-legacy-nvidia` | Add the Maxwell-compatible `nvidia-legacy` variant - see `legacy-nvidia.md` | review |

Each feature branch was created with:

```bash
git switch experimental
git switch -c experimental-<topic> experimental
```

They are review branches: nothing is merged into `experimental` until it has
been tested.

## Looking at the branches

```bash
# Full graph
git log --oneline --graph --decorate --all

# What a feature branch changes compared to experimental
git diff experimental..experimental-branding

# Just the file list / stats
git diff --stat experimental..experimental-legacy-nvidia

# Switch to a branch to inspect or test it
git switch experimental-gnome-free
git switch experimental
```

## Keeping branches in sync

`experimental` tracks `main`. When main has newer commits:

```bash
git switch experimental
git merge main
```

To refresh a feature branch with the latest experimental work:

```bash
git switch experimental-<topic>
git merge experimental
```

Resolve conflicts on the feature branch, not during promotion.

## Promotion

Merging `experimental` into `main` is the promotion step:

```bash
git switch main
git merge experimental
```

After a feature branch has been merged into `experimental`, it can be deleted:

```bash
git branch -d experimental-<topic>
```

## Current context

- `experimental` contains the maintenance/audit fixes (the former
  `maintenance` branch, now deleted) plus the experimental CI logic.
- Until `experimental` is merged into `main`, scheduled runs use main's
  workflow, so the automatic experimental rebuild on new Bazzite bases only
  works after that merge.
- Feature branches do not trigger CI: the workflow only builds on
  `main`, `testing` and `experimental`.
- Pushing `experimental` is what builds `spacium-experimental:latest`
  (unsigned).
