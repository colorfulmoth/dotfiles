# Updating an existing machine

`mise.toml` is authoritative for declared env, versions, and packages. This document describes the maintenance workflow.

## Normal update

```sh
mise bootstrap --update
mise upgrade
mise bootstrap packages upgrade --manager dnf
mise bootstrap packages upgrade --manager flatpak-user
sudo dnf upgrade --refresh
```

What each line does:

| Command | Scope |
| --- | --- |
| `mise bootstrap --update` | Pull the adopted repo over SSH and apply the current config |
| `mise upgrade` | Upgrade mise-managed CLI tools only |
| `mise bootstrap packages upgrade --manager dnf` | Upgrade declared RPMs |
| `mise bootstrap packages upgrade --manager flatpak-user` | Upgrade declared user Flatpaks |
| `sudo dnf upgrade --refresh` | Upgrade remaining system RPMs |

Plain `mise bootstrap` installs missing things only. Without `--update`, the machine keeps using the commit it already has.

The adopted remote is SSH, so no GitHub login is needed. Make sure the Proton Pass agent has the key you use:

```sh
mise exec -- pass-cli login          # if the vault session is missing
mise bootstrap --update
```

## Keyring backend migration

`mise.toml` sets `PROTON_PASS_LINUX_KEYRING=dbus` for shells/tasks and for the generated agent unit. When moving from the old kernel keyring, `pass-cli` may force-logout once because the old local encryption key is not in the new backend. After `mise bootstrap` has applied the config:

```sh
mise exec -- pass-cli login
mise run bootstrap
```

The second command re-syncs `~/.ssh/proton-pass/*.pub` from the agent's keys. Until that login succeeds, the agent service will fail and restart with `no session`; that is expected during the migration. No `systemctl` command or manual service restart is needed.

## One-shot upgrade

```sh
mise bootstrap --upgrade
```

This upgrades tools and all managed packages together.

To run the other bootstrap phases without upgrading packages:

```sh
mise bootstrap --upgrade --skip packages
mise bootstrap packages apply
```

`packages apply` installs missing declared packages; it does not upgrade them.

## Versions

All tools use `latest` except Node, which uses `lts`. Different machines can resolve different versions at different times; that is intentional.

`mise.lock` is machine-local and must not be committed. Use `mise upgrade` to move one machine forward.

## After a Fedora major upgrade

Install the matching RPM Fusion release RPMs:

```sh
sudo dnf install \
  https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
  https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
```

The `pre-packages` bootstrap hook also installs these if they are missing.
