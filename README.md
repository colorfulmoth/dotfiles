# dotfiles

Fedora desktop setup driven by [mise](https://mise.jdx.dev). It installs CLI tools, system packages, Flatpak apps, shell/SSH dotfiles, and a Proton Pass-backed SSH agent.

`mise.toml` is the **single source of truth** for what this repo manages, including `PROTON_PASS_LINUX_KEYRING=dbus`. This README is the short human path; detailed context lives in [`docs/`](docs/).

## Fresh machine

Use your fork's `owner/repo` below (for upstream, `colorfulmoth/dotfiles`). The first clone is HTTPS because SSH port 22 is unreliable on some networks; bootstrap switches `origin` to SSH at the end.

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

mise exec github:protonpass/pass-cli@latest -- pass-cli login
mise bootstrap --adopt <owner>/<repo>
```

`sudo` may be requested for RPM Fusion and `dnf` steps. No reboot is needed. A Proton Pass vault with SSH keys is needed for the bootstrap tasks, not for the initial HTTPS clone. The D-Bus Secret Service (KDE Wallet on Plasma) must be available and unlocked; `mise.toml` selects it so the local encryption key survives reboots.

Full details: [docs/bootstrap.md](docs/bootstrap.md).

## First shell after bootstrap

Open a new shell so the managed bashrc is loaded, then bind this repo to one of your vault keys:

```sh
mise exec -- pass-cli login
mise run bootstrap
git-ssh-identity <selector> you@example.com
```

If `pass-cli` reports a stale kernel-backed session, the login above is the one-time migration to the D-Bus-backed key. `mise bootstrap` regenerates and applies the agent service from `mise.toml`; no manual service commands are needed.

`git-ssh-identity` sets `user.email`, SSH signing, and a key-limited `core.sshCommand`. Commit/tag signing is opt-in.

Details: [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md).

## Update an existing machine

```sh
mise bootstrap --update
mise upgrade
mise bootstrap packages upgrade --manager dnf
mise bootstrap packages upgrade --manager flatpak-user
sudo dnf upgrade --refresh
```

Plain `mise bootstrap` installs what is missing; it does not pull and does not upgrade. If the SSH pull fails, log in to the vault with `mise exec -- pass-cli login`, reapply with `mise bootstrap`, then retry.

Details and variants: [docs/updating.md](docs/updating.md).

## Quick check

```sh
mise bootstrap --dry-run
mise bootstrap status
mise doctor
```

More checks and fixes: [docs/verification-and-troubleshooting.md](docs/verification-and-troubleshooting.md).

## What lives where

| Path | Purpose |
| --- | --- |
| `mise.toml` | Authoritative tools, env, packages, hooks, services, dotfiles, aliases, and tasks |
| `dotfiles/` | Sources for shell/SSH config — edit here, not in `$HOME` |
| `files/microsoft.asc` | VS Code repo signing key |
| `docs/` | Setup, SSH, update, verification, and maintenance details |

AppImages are not managed here; Gear Lever owns them. Machine-local extras belong in `~/.bashrc.local`, `~/.bash_profile.local`, and `~/.ssh/config.d/*.conf`.

Details: [docs/maintenance.md](docs/maintenance.md).

## Secrets

Private keys stay in Proton Pass; the vault session and `pass-cli` local encryption key stay in KDE Wallet via the D-Bus Secret Service. No private keys, tokens, passphrase files, or session keys are stored in this repo. Only public key selectors are written to `~/.ssh/proton-pass/`.

Full explanation: [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md).
