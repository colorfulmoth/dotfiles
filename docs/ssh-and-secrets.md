# SSH identities and secrets

## Proton Pass agent & D-Bus keyring

`config.toml` declares a user systemd service (`dev.mise.proton-pass-agent.service`) that runs:

```sh
mise exec -- pass-cli ssh-agent start --socket-path ~/.ssh/proton-pass-agent.sock
```

`PROTON_PASS_LINUX_KEYRING=dbus` is set in two places in `config.toml`—`[env]` (for shells, tasks, and `mise exec`) and `[bootstrap.services.proton-pass-agent].environment` (for the generated systemd unit). Keep both in sync; `mise bootstrap` regenerates and applies the unit without manual `systemctl` commands.

`pass-cli` stores its local encryption key in the desktop D-Bus Secret Service (KDE Wallet on Plasma, GNOME Keyring on Silverblue) so the session persists across reboots. If the Secret Service is unavailable or locked, `pass-cli` fails hard instead of falling back to the kernel keyring.

Verify the Secret Service is running and unlocked:

```sh
dbus-send --session \
  --dest=org.freedesktop.DBus \
  --type=method_call \
  --print-reply \
  /org/freedesktop/DBus \
  org.freedesktop.DBus.ListNames |
  grep -F 'org.freedesktop.secrets'

timeout 5 secret-tool lookup mise-dotfiles probe >/dev/null 2>&1
printf 'exit=%s\n' "$?"   # 1 = reachable and unlocked (no matching item)
```

If the vault session is missing later, re-authenticate and re-sync selectors:

```sh
mise exec -- pass-cli login
mise run bootstrap
```

## Public key selectors (`ssh-keys-sync`)

`mise run ssh-keys-sync` (also triggered by `mise run bootstrap`) reads public keys from the agent via `ssh-add -L` and writes one selector file per key comment:

```text
~/.ssh/proton-pass/<comment>.pub
```

- Spaces and slashes in key comments become `_` in filenames.
- Duplicate key comments fail the task; give each vault key a unique comment.
- Stale selectors produce a warning and are left in place.

## Managed SSH config

- `dotfiles/ssh/config` → `~/.ssh/config` (`0600`): includes `~/.ssh/config.d/*.conf` first, then sets `IdentityAgent ~/.ssh/proton-pass-agent.sock` and keepalives under `Host *`. Because OpenSSH uses first-value-wins, local host blocks can override defaults (set `IdentityAgent` explicitly, or `none`, to use another agent).
- `dotfiles/ssh/config.d/github.conf`: routes `github.com` to `ssh.github.com:443` to avoid port-22 blocks.
- `dotfiles/ssh/config.d/example.conf`: copy to a new filename in `~/.ssh/config.d/` for machine-local hosts.
- `dotfiles/bashrc` also exports `SSH_AUTH_SOCK=~/.ssh/proton-pass-agent.sock` when the socket exists and `SSH_AUTH_SOCK` is unset.

## Binding a Git identity

Inside any repository (including `~/.config/mise`):

```sh
git-ssh-identity <selector> <email> ["Display Name"]
```

This helper (from `dotfiles/bashrc.d/git-commands.sh`):
- Reads `~/.ssh/proton-pass/<selector>.pub` (converting spaces and `/` to `_`).
- Sets `user.email` (and `user.name` when `"Display Name"` is provided).
- Configures `gpg.format ssh`, `user.signingkey`, and `commit.gpgsign true`. Add the same public key as a **Signing Key** on GitHub/GitLab if you want Verified badges.
- Sets `core.sshCommand` with `IdentitiesOnly=yes` targeting the Proton Pass agent socket.

It does **not** rewrite `origin` and does **not** enable tag signing. To sign tags as well:

```sh
git config tag.gpgsign true
```

## Secrets boundary

- Never commit private keys, API tokens, passphrase files, or vault session keys to this repository.
- Private SSH keys stay in Proton Pass; `~/.ssh/proton-pass/*.pub` files are public selectors only.
- Machine-local secrets or env pointers belong in `~/.bashrc.local` or local files outside this repo.
