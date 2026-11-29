# Verification and troubleshooting

## Health checks

### Active variant, bootstrap, packages, and dotfiles

```sh
mise config ls
cat ~/.config/mise/miserc.local.toml
mise bootstrap --dry-run
mise bootstrap status
mise bootstrap packages status
mise dot status
mise doctor
```

### Proton Pass agent & keyring

```sh
mise bootstrap services status
PASS_LOG_LEVEL=info mise exec -- pass-cli info 2>&1 |
  grep -F 'Linux keyring: using zbus secret service (persistent)'
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
```

### SSH & Git remote

```sh
SSH_AUTH_SOCK="$HOME/.ssh/proton-pass-agent.sock" ssh-add -l
ls -l ~/.ssh/proton-pass
git -C ~/.config/mise remote -v
git -C ~/.config/mise ls-remote origin HEAD
```

## Common fixes

| Symptom | Fix |
| --- | --- |
| Existing `~/.bashrc` or `~/.bash_profile` blocks bootstrap | Re-run with `mise bootstrap --force-dotfiles` to replace default files |
| Wrong variant active (or missing `miserc.local.toml`) | Run `mise -E fedora bootstrap --save-env` or `mise -E silverblue bootstrap --save-env` |
| `dnf` package errors on Silverblue (`system_packages.ostree`) | Silverblue uses a pure base image with zero layered RPMs; move `dnf:` entries to `config.fedora.toml` or use a Flatpak in `config.silverblue.toml` |
| `node` fails with missing `libatomic.so.1` inside Toolbx/Distrobox | Run `sudo dnf install -y libatomic` inside the container, then `mise -E dev install` |
| Vault session missing | Run `mise exec -- pass-cli login`, then `mise run bootstrap` |
| Secret Service locked or unavailable | Unlock your desktop session (KDE Wallet on Plasma / GNOME Keyring on Silverblue) and retry (see [ssh-and-secrets.md](ssh-and-secrets.md)) |
| No agent socket | Run `mise bootstrap services apply` (or `mise bootstrap`) |
| No keys in agent | Unlock the vault, run `mise exec -- pass-cli login`, then `mise run ssh-keys-sync` |
| SSH pull/push authentication fails | Confirm `origin` is SSH (`git -C ~/.config/mise remote -v`), verify `git-ssh-identity` was run, and check `ssh-add -l` |
| GitHub SSH times out | `dotfiles/ssh/config.d/github.conf` routes `github.com` over port 443; check local overrides in `~/.ssh/config.d/` |
| Tags are not signed | `git-ssh-identity` enables `commit.gpgsign` only; run `git config tag.gpgsign true` if desired |

## After a Fedora major upgrade

- **Standard Fedora (`config.fedora.toml`):** The `pre-packages` hook installs RPM Fusion release RPMs if missing, and they normally carry forward across upgrades. To reinstall them manually for a new Fedora version:
  ```sh
  sudo dnf install \
    https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
    https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
  ```
- **Fedora Silverblue (`config.silverblue.toml`):** Upgrade or rebase the base image with `rpm-ostree` / GNOME Software; no layered RPMs need re-syncing.
