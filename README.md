# <owner>/<repo>

Home setup for Fedora Cosmic Atomic / Bluefin, driven by [mise](https://mise.jdx.dev).
mise manages the CLI tools, the Flatpak apps, the Proton Pass SSH-agent service,
and the one layered system library we need (`libatomic`). Node is installed via
mise (`lts`) as the runtime for Vite+ (`viteplus`, the `vp` command). AppImages
are not managed here — [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever)
owns those on each machine.

## Fresh machine

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update
mise bootstrap --adopt <owner>/<repo>
```

`--adopt` clones this repository to `~/.config/mise` and applies the full
bootstrap. Add `--yes` to skip confirmation prompts in non-interactive runs.

### First boot: the libatomic reboot

Atomic Fedora images do not ship `libatomic`, which the mise-managed `node`
binary needs. The bootstrap layers it with `rpm-ostree install` (mise's `dnf:`
manager with `system_packages.ostree = "layer"`) and prints a **reboot notice**.
The layer only becomes active after a reboot, so:

1. Let the first bootstrap finish. If a tool install complains about
   `libatomic.so.1` being missing, that is expected at this point.
2. Reboot the machine.
3. Re-run the bootstrap so any tool install that tripped over the missing
   library completes: `mise bootstrap`.
4. Confirm the layer is live: `rpm -q libatomic && node --version`.

Subsequent bootstraps are normal — `mise bootstrap packages status` reports the
package as installed once the reboot has happened.

After the first bootstrap (and the reboot above):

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

Then update the three layers separately:

```sh
mise bootstrap                                         # install anything newly declared, no upgrades
mise upgrade                                           # upgrade [tools] only
mise bootstrap packages upgrade --manager flatpak-user # Zed + Gear Lever via flatpak update
rpm-ostree upgrade                                     # base image + layered libatomic, then reboot
```

Do **not** use `mise bootstrap --upgrade` on an Atomic host. It runs the package
upgrade step across all managers, including `dnf:`, and layered packages cannot
be upgraded individually — mise fails with a hint to run `rpm-ostree upgrade`.
That is expected: `libatomic` updates together with the base image.

If you want the full bootstrap phases in one run but still avoid the dnf upgrade,
use `mise bootstrap --upgrade --skip packages` followed by
`mise bootstrap packages apply`. `apply` installs missing packages without
upgrading installed ones.

## What is managed

- `mise.toml` — tools, the `libatomic` rpm-ostree layer, Zed and Gear Lever via
  Flathub, the Proton Pass SSH-agent user service, shell aliases, and dotfile
  entries.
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

`pass-cli` keeps its session key in the D-Bus Secret Service
(`PROTON_PASS_LINUX_KEYRING=dbus`, set in `bashrc` and the agent service), so a
login survives reboot. The Secret Service must be running and unlocked at login;
with a locked keyring `pass-cli` fails rather than falling back. Switching to this
backend forces one `pass-cli logout --force` followed by `pass-cli login`, because
the previous session key was held in the kernel keyring, which is wiped on reboot.

## Verify

```sh
mise bootstrap --dry-run
mise bootstrap status
mise bootstrap packages status
mise bootstrap packages apply --manager dnf --dry-run
rpm -q libatomic
rpm-ostree status                    # shows the layered package / pending reboot
mise dot status
mise bootstrap services status
systemctl --user status dev.mise.proton-pass-agent.service
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
flatpak list --user --columns=application   # expect dev.zed.Zed, it.mijorus.gearlever
mise doctor
```
