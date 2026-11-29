# Bootstrap details

`mise.toml` is authoritative for the exact tools, env, packages, hooks, services, and dotfiles. This document explains the flow around it.

## Fresh machine sequence

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

# Log in to the vault holding your SSH keys.
mise exec github:protonpass/pass-cli@latest -- pass-cli login

# Clone to ~/.config/mise and apply everything.
mise bootstrap --adopt <owner>/<repo>
```

Use your fork's `owner/repo`; for upstream it is `colorfulmoth/dotfiles`. The public clone uses HTTPS and no GitHub token, because SSH to `github.com:22` is blocked on some networks. The final bootstrap task switches `origin` to `git@github.com:<owner>/<repo>.git`.

`--yes` skips confirmation prompts in non-interactive runs.

If you are already inside a clone, apply the current config with:

```sh
mise bootstrap
```

## Prerequisites

- Fedora desktop host.
- `sudo` for the first RPM Fusion / `dnf` setup.
- A Proton Pass vault containing the SSH keys you want to use. The vault is needed for bootstrap tasks, not for the HTTPS clone.
- A D-Bus Secret Service provider. On KDE Plasma this is KDE Wallet via `ksecretd` / `kwalletd6`, unlocked by desktop login.

`mise.toml` sets `PROTON_PASS_LINUX_KEYRING=dbus` so `pass-cli` stores its local encryption key in the Secret Service and it survives reboots. There is no silent fallback: if the service is unavailable or locked, `pass-cli` fails. Do not add shell-local exports or `environment.d` files; the value belongs in `mise.toml`.

Check the Secret Service before bootstrapping:

```sh
dbus-send --session \
  --dest=org.freedesktop.DBus \
  --type=method_call \
  --print-reply \
  /org/freedesktop/DBus \
  org.freedesktop.DBus.ListNames |
  grep -F 'org.freedesktop.secrets'
```

If the vault session is missing later, run:

```sh
mise exec -- pass-cli login
```

`mise bootstrap` regenerates and applies the agent service from `mise.toml`; no manual `systemctl` or service restart is needed.

## What happens before packages

The `pre-packages` hooks are idempotent:

1. Add Flathub at **user** scope so Flatpak apps need no polkit prompt.
2. Install the RPM Fusion release RPMs by URL if they are missing. These carry repo config and keys forward across Fedora upgrades.
3. Refresh metadata with `flatpak update --user --assumeyes` and `sudo dnf update --assumeyes`.

Microsoft's public signing key is shipped as `files/microsoft.asc` and deployed to `/etc/pki/rpm-gpg/` so the VS Code repo works even when remote `gpgkey=` URLs are unavailable. The repo definition in `mise.toml` references `file:///etc/pki/rpm-gpg/microsoft.asc`.

After the first bootstrap, no reboot is needed.

## Tool notes

- Node uses `lts`; it is the runtime for Vite+ (`vp`).
- Other CLI tools use `latest` in `mise.toml`.
- `github:protonpass/pass-cli` is installed from release binaries with a custom asset pattern, not from ubi/brew/cargo.

## Shell startup

Both shell startup files are owned by `[dotfiles]`, so mise does not write activation blocks into them. `dotfiles/bashrc` performs activation explicitly.

After the first bootstrap, **open a new shell** so `~/.bashrc` is loaded. Then set up an SSH identity as described in [ssh-and-secrets.md](ssh-and-secrets.md).

Machine-local extras are deliberately not overwritten:

```sh
~/.bashrc.local
~/.bash_profile.local
~/.ssh/config.d/*.conf    # except files explicitly listed in mise.toml
```

## Bootstrap flags

| Command | Effect |
| --- | --- |
| `mise bootstrap` | Install/apply what is declared; no pull, no upgrades |
| `mise bootstrap --adopt <owner>/<repo>` | Clone to `~/.config/mise` and apply everything |
| `mise bootstrap --update` | Pull over SSH, then apply |
| `mise bootstrap --upgrade` | Upgrade tools and all managed packages |
| `mise bootstrap --dry-run` | Preview changes |
| `mise bootstrap --skip packages` | Skip the package phase |
| `mise bootstrap services apply` | Apply just the declared services |
