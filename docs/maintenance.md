# Maintenance notes

## Source of truth

`mise.toml` is the single authoritative config for tools, packages, hooks, services, dotfile mappings, aliases, and tasks. The README and `docs/` explain how to use that config; they are not a second inventory to keep in sync.

When something changes, edit `mise.toml` and then run:

```sh
mise bootstrap
```

## Forking

Replace `<owner>/<repo>` in the docs and commands with your own GitHub owner and repo name. The first bootstrap clones over HTTPS and the final task switches `origin` to SSH, so later pulls require a working key in the Proton Pass agent.

## Editing dotfiles

Edit files under `dotfiles/`, then apply them:

```sh
mise dot apply
```

Do not edit the live files in `$HOME` directly; bootstrap will overwrite managed targets.

Managed targets include `~/.bashrc`, `~/.bash_profile`, `~/.bashrc.d/`, `~/.ssh/config`, `~/.ssh/config.d/github.conf`, and `~/.ssh/config.d/example.conf`.

Machine-local files are left alone:

```text
~/.bashrc.local
~/.bash_profile.local
~/.ssh/config.d/*.conf    # except files explicitly listed in mise.toml
```

## AppImages

No AppImage is installed or managed by mise. [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) is installed as a user Flatpak and is the single place to add, update, and launch AppImages on this machine.

## Version policy

Tools use `latest` except Node (`lts`). Do not commit `mise.lock`; each machine tracks its own resolved versions. See [updating.md](updating.md) for upgrade commands.

## Secrets

Never add private keys, tokens, passphrase files, or vault session keys to this repo. See [ssh-and-secrets.md](ssh-and-secrets.md) for the Proton Pass model and public-selector handling.
