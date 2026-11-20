# <owner>/<repo>

Home setup for Fedora Cosmic Atomic / Bluefin, driven by [mise](https://mise.jdx.dev).
mise manages the CLI tools, the Flatpak apps, and the Proton Pass SSH-agent
service. Node comes from [Vite+](https://vite.plus) (`viteplus`), not mise.
AppImages are not managed here —
[Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) owns those on each
machine.

## Fresh machine

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update
mise bootstrap --adopt <owner>/<repo>
```

`--adopt` clones this repository to `~/.config/mise` and applies the full
bootstrap. Add `--yes` to skip confirmation prompts in non-interactive runs.

After the first bootstrap:

```sh
pass-cli login                                        # one-time; fills the OS keychain
systemctl --user restart dev.mise.proton-pass-agent.service
ssh-add -l -S "$HOME/.ssh/proton-pass-agent.sock"     # should list vault keys
```

Copy any host blocks you need into `~/.ssh/config.d/*.conf`. The repo owns only
the global SSH defaults and the `Include` line, so local host files are never
overwritten.

## Versions

Tools use `latest` on purpose. Different machines can resolve different versions
at different times, and that is fine. Do not commit `mise.lock`; each machine
tracks its own current versions. Use `mise upgrade` to move one machine forward.

## Updating an existing machine

First pull the current config into the adopted clone and apply it:

```sh
mise bootstrap --update
```

Plain `mise bootstrap` does **not** pull; without `--update` the machine keeps
using the commit it already has.

Then update the two layers separately:

```sh
mise bootstrap                                         # install anything newly declared, no upgrades
mise upgrade                                           # upgrade [tools] only
mise bootstrap packages upgrade --manager flatpak-user # Zed + Gear Lever via flatpak update
```

`mise bootstrap --upgrade` upgrades both tools and packages in one run if you
prefer fewer commands.

## What is managed

- `mise.toml` — tools (including Vite+ for Node), Zed and Gear Lever via Flathub,
  the Proton Pass SSH-agent user service, shell aliases, and dotfile entries.
- `dotfiles/bashrc`, `dotfiles/bash_profile` — copied into `$HOME`.
- `dotfiles/bashrc.d/` — symlinked file-by-file into `~/.bashrc.d`.
- `dotfiles/ssh/config` — copied to `~/.ssh/config` (`0600`).
- `dotfiles/ssh/config.d/example.conf` — a template; other files there are left alone.

Machine-local shell extras can go in `~/.bashrc.local` or `~/.bash_profile.local`;
the managed shell files source them when present. The `bastion` SSH alias lives
there too, since it is specific to one machine.

## AppImages

No AppImage is installed or managed by mise. Gear Lever is installed as a
user-scope Flatpak and is the single place to add, update, and launch AppImages
on this machine (it generates desktop entries and app metadata for them).

## Secrets

No private keys, tokens, or passphrase files are stored here. SSH keys live in
the Proton Pass vault and are exposed by the `dev.mise.proton-pass-agent.service`
systemd user unit. `PULUMI_CONFIG_PASSPHRASE_FILE` is only a path to a local file.

## Verify

```sh
mise bootstrap --dry-run
mise bootstrap status
mise bootstrap packages status
mise dot status
mise bootstrap services status
systemctl --user status dev.mise.proton-pass-agent.service
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
flatpak list --user --columns=application   # expect dev.zed.Zed, it.mijorus.gearlever
mise doctor
```
