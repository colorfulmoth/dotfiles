# Verification and troubleshooting

## Quick check

```sh
mise bootstrap --dry-run
mise bootstrap status
mise doctor
```

## Deep checks

### Bootstrap and packages

```sh
mise bootstrap packages status
mise bootstrap packages apply --manager dnf --dry-run
rpm -q libatomic openssl3-libs code mesa-va-drivers-freeworld steam-devices
rpm -q rpmfusion-free-release rpmfusion-nonfree-release
code --version
flatpak list --user --columns=application
```

Expected user Flatpaks include:

```text
dev.zed.Zed
it.mijorus.gearlever
com.valvesoftware.Steam
com.slack.Slack
com.google.Chrome
com.protonvpn.www
```

### Dotfiles

```sh
mise dot status
```

Managed files come from `dotfiles/` as declared in `mise.toml`. Edit the source in the repo, not the live file in `$HOME`.

### SSH and identity

```sh
mise run ssh-keys-sync
ls -l ~/.ssh/proton-pass
SSH_AUTH_SOCK="$HOME/.ssh/proton-pass-agent.sock" ssh-add -l
git -C ~/.config/mise config --local core.sshCommand
git -C ~/.config/mise remote -v
git ls-remote origin HEAD
```

The expected remote is:

```text
git@github.com:<owner>/<repo>.git
```

### Agent service and keyring backend

```sh
mise bootstrap services status
mise bootstrap services apply --dry-run
mise exec -- pass-cli info
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
```

Confirm `pass-cli` selected the persistent D-Bus backend:

```sh
PASS_LOG_LEVEL=info mise exec -- pass-cli info 2>&1 |
  grep -F 'Linux keyring: using zbus secret service (persistent)'
```

If this reports a stale kernel-backed session, do the one-time migration described in [updating.md](updating.md).

## Common fixes

| Symptom | Fix |
| --- | --- |
| Vault session missing | Run `mise exec -- pass-cli login` |
| Secret Service locked/unavailable | Unlock the desktop session / KDE Wallet, then retry |
| SSH pull fails with authentication error | Reapply with `mise bootstrap`, ensure the right vault key is selected, then retry |
| No agent socket | Run `mise bootstrap services apply` or `mise run bootstrap` |
| No keys in agent | Unlock the vault and run `mise exec -- pass-cli login`, then `mise run bootstrap` |
| Old kernel-backed session detected | One-time `mise exec -- pass-cli login` |
| Commits are not signed | Enable `commit.gpgsign` / `tag.gpgsign` explicitly; the helper does not turn them on |
| GitHub SSH times out | `github.conf` already routes `github.com` to `ssh.github.com:443`; check local overrides in `~/.ssh/config.d/` |
