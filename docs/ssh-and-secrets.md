# SSH identities and secrets

## Proton Pass agent

`mise.toml` declares a user `systemd` service:

```text
dev.mise.proton-pass-agent.service
```

It runs:

```sh
mise exec -- pass-cli ssh-agent start --socket-path ~/.ssh/proton-pass-agent.sock
```

The service restarts on failure and requires the `pass-cli` tool to be available. On KDE Plasma, `pass-cli` keeps its vault session in the desktop Secret Service (KDE Wallet), unlocked by desktop login. No session key is stored in this repo.

The managed `~/.bashrc` exports `SSH_AUTH_SOCK` to `~/.ssh/proton-pass-agent.sock` when that socket exists and `SSH_AUTH_SOCK` is not already set.

## Public key selectors

The `ssh-keys-sync` task runs as part of `mise run bootstrap`:

```sh
mise run ssh-keys-sync
```

It waits briefly for the agent socket, reads keys from `ssh-add -L`, and writes one public key per key comment to:

```text
~/.ssh/proton-pass/<comment>.pub
```

Spaces and slashes in comments become `_` in filenames. Duplicate comments are an error; stale selectors produce a warning but are not deleted. No private key is ever written to disk by this repo.

Key names are derived from vault key comments; nothing is hardcoded here.

## Managed SSH config

`dotfiles/ssh/config` is copied to `~/.ssh/config` with mode `0600`. It includes `~/.ssh/config.d/*.conf` and sets global defaults:

```text
Host *
    IdentityAgent ~/.ssh/proton-pass-agent.sock
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

OpenSSH uses first-value-wins, so local host blocks can override these defaults. `IdentityAgent` overrides `SSH_AUTH_SOCK`; a local block must set `IdentityAgent` (or `none`) to use a different agent.

`~/.ssh/config.d/github.conf` is managed and routes GitHub SSH over port 443 to avoid port-22 timeouts:

```text
Host github.com
    HostName ssh.github.com
    Port 443
    User git
```

Other files in `~/.ssh/config.d/` are local and are not overwritten unless explicitly added in `mise.toml`.

## Binding a Git identity

After opening a new shell:

```sh
git-ssh-identity <selector> <email> [display-name]
```

The helper:

- reads `~/.ssh/proton-pass/<selector>.pub`,
- sets `user.email`,
- optionally sets `user.name` when `display-name` is provided,
- sets `gpg.format ssh` and `user.signingkey` from that public key,
- sets `core.sshCommand` to offer only that key through the Proton Pass agent.

It does **not** rewrite `origin`. Bootstrap has already done that. It also does not enable signing; if you want signed commits/tags, enable them yourself:

```sh
git config commit.gpgsign true
git config tag.gpgsign true
```

Use a different selector per identity. Spaces and slashes become `_` in the `.pub` filename.

## Secrets policy

- No private keys, tokens, passphrase files, or vault session keys are stored here.
- SSH private keys live in Proton Pass and are exposed only by the agent socket.
- `~/.ssh/proton-pass/*.pub` files are public selectors used with `IdentitiesOnly`.
- `PULUMI_CONFIG_PASSPHRASE_FILE`, when set, contains only a path to a local file outside the repo.
- Public clone uses no GitHub token; later pulls use the Proton Pass SSH agent.
