# <owner>/<repo>

Home setup for Fedora Cosmic Atomic / Bluefin, driven by [mise](https://mise.jdx.dev).
mise manages the CLI tools, the Flatpak apps (including Steam), the RPM Fusion
repos, the Proton Pass SSH-agent service, and several layered OS packages
(`libatomic`, `openssl3-libs`, VS Code, `mesa-va-drivers-freeworld`, and
`steam-devices`). Node is installed via mise (`lts`) as the runtime for Vite+
(`viteplus`, the `vp` command). AppImages are not
managed here — [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) owns
those on each machine.

## Fresh machine

This repo is private, so the first clone must authenticate over SSH with your
personal GitHub key. `gh` is not used at all — it stays reserved for work.

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

# One-time: log in to the Proton Pass vault holding your SSH keys.
mise exec github:protonpass/pass-cli@latest -- pass-cli login

# Temporary pass-cli agent, on its own socket, for the initial private clone.
mise exec github:protonpass/pass-cli@latest -- \
  pass-cli ssh-agent daemon start \
  --socket-path "$HOME/.ssh/bootstrap-agent.sock" \
  --pid-file "$HOME/.ssh/bootstrap-agent.pid"
export SSH_AUTH_SOCK="$HOME/.ssh/bootstrap-agent.sock"

# Materialize every agent key as a public selector (no private key on disk).
install -d -m 700 "$HOME/.ssh/proton-pass"
ssh-add -L | while IFS= read -r line; do
  name=$(printf '%s\n' "$line" | cut -d' ' -f3-)
  [ -n "$name" ] || continue
  printf '%s\n' "$line" > "$HOME/.ssh/proton-pass/$(printf '%s' "$name" | tr ' /' '__').pub"
done
chmod 600 "$HOME/.ssh/proton-pass"/*.pub

# Clone + bootstrap, forcing only the personal key for this private clone.
GIT_SSH_COMMAND="ssh -o IdentityAgent=$SSH_AUTH_SOCK -o IdentitiesOnly=yes -i $HOME/.ssh/proton-pass/personal.pub" \
  mise bootstrap --adopt git@github.com:<owner>/<repo>.git

# Bootstrap installed its own agent service; retire the temporary one.
mise exec github:protonpass/pass-cli@latest -- \
  pass-cli ssh-agent daemon stop --pid-file "$HOME/.ssh/bootstrap-agent.pid"
export SSH_AUTH_SOCK="$HOME/.ssh/proton-pass-agent.sock"
```

If `mise exec` cannot resolve the pass-cli asset before the repo exists, install
it with `curl -fsSL https://proton.me/download/pass-cli/install.sh | bash` and
drop the `mise exec ... --` prefix from those three lines. If `ssh-add -L` is
empty right after starting the temporary agent, wait a moment for the vault to
load and retry. `--adopt` clones this repository to
`~/.config/mise` and applies the full bootstrap. Add `--yes` to skip confirmation
prompts in non-interactive runs.

### First boot: the layered-package reboot

Atomic Fedora images do not ship `libatomic`, which the mise-managed `node`
binary needs; VS Code comes from Microsoft's RPM repo; AMD VA-API codecs come
from RPM Fusion; and Steam needs its controller udev rules. All of these are
layered via mise's `dnf:` manager with `system_packages.ostree = "layer"`, which
runs `rpm-ostree install` and prints a **reboot notice**. Before packages are
installed, a `pre-packages` hook installs the RPM Fusion release RPMs by URL
with `--apply-live`, so the repo config and signing keys keep propagating on
updates. That hook needs `sudo` and refuses to run while another deployment is
staged — reboot first, then re-run `mise bootstrap`.

Layers only become active after a reboot, so:

1. Let the first bootstrap finish. If a tool install complains about
   `libatomic.so.1` being missing, that is expected at this point.
2. Reboot the machine.
3. Re-run the bootstrap so any tool install that tripped over the missing
   library completes: `mise bootstrap`.
4. Confirm the layers are live:
   `rpm -q libatomic openssl3-libs code mesa-va-drivers-freeworld steam-devices && code --version`.

Subsequent bootstraps are normal — `mise bootstrap packages status` reports the
packages as installed once the reboot has happened.

After the first bootstrap (and the reboot above):

```sh
pass-cli login                                        # if not already done above
systemctl --user restart dev.mise.proton-pass-agent.service
mise run bootstrap                                     # (re)generate every ~/.ssh/proton-pass/*.pub
cd ~/.config/mise
git-ssh-identity personal dotfiles@example.com              # bind this repo to the personal key
```

`git-ssh-identity <name> [email]` reads `~/.ssh/proton-pass/<name>.pub` and sets
`user.signingkey` and a `core.sshCommand` that offers only that key. Use a
different name in work repos, e.g. `git-ssh-identity work you@example.com`.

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

Then update the layers separately:

```sh
mise bootstrap                                         # install anything newly declared, no upgrades
mise upgrade                                           # upgrade [tools] only
mise bootstrap packages upgrade --manager flatpak-user # Zed, Gear Lever, Steam via flatpak update
rpm-ostree upgrade                                     # base image + all layered RPMs, then reboot
```

Do **not** use `mise bootstrap --upgrade` on an Atomic host. It runs the package
upgrade step across all managers, including `dnf:`, and layered packages cannot
be upgraded individually — mise fails with a hint to run `rpm-ostree upgrade`.
That is expected: all layered RPMs update together with the base image.

If you want the full bootstrap phases in one run but still avoid the dnf upgrade,
use `mise bootstrap --upgrade --skip packages` followed by
`mise bootstrap packages apply`. `apply` installs missing packages without
upgrading installed ones.

After a Fedora major-release upgrade, refresh the RPM Fusion release RPMs as the
[wiki](https://rpmfusion.org/Howto/OSTree) describes:

```sh
sudo rpm-ostree update --uninstall rpmfusion-free-release --uninstall rpmfusion-nonfree-release \
  --install rpmfusion-free-release --install rpmfusion-nonfree-release
```

## What is managed

- `mise.toml` — tools, the RPM Fusion release-RPM hook, the `libatomic`,
  `openssl3-libs`, VS Code, `mesa-va-drivers-freeworld`, and `steam-devices`
  rpm-ostree layers (plus the VS Code repo definition), Zed, Gear Lever, and
  Steam via Flathub, the Proton Pass SSH-agent user service, shell aliases,
  dotfile entries, and the `ssh-keys-sync` task (run by `bootstrap`) that writes
  one public selector per agent key into `~/.ssh/proton-pass/`.
- `files/microsoft.asc` — Microsoft's public signing key, deployed to
  `/etc/pki/rpm-gpg/` so rpm-ostree can verify the VS Code repo (it cannot
  import keys into the read-only rpmdb, and remote `gpgkey=` URLs are unreliable).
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
systemd user unit. `~/.ssh/proton-pass/*.pub` are only the public halves, copied
from the agent so OpenSSH's `IdentitiesOnly` can select one identity; no private
key is ever written to disk. `PULUMI_CONFIG_PASSPHRASE_FILE` is only a path to a
local file.

`pass-cli` keeps its vault session in the desktop Secret Service (KDE Wallet on
KDE Plasma). The session is unlocked by the desktop login and is never written
to this repo.

## Verify

```sh
mise bootstrap --dry-run
mise bootstrap status
mise bootstrap packages status
mise bootstrap packages apply --manager dnf --dry-run
rpm -q libatomic openssl3-libs code mesa-va-drivers-freeworld steam-devices
rpm -q rpmfusion-free-release rpmfusion-nonfree-release
code --version
rpm-ostree status                    # shows the layered packages / pending reboot
mise dot status
mise run ssh-keys-sync                         # one .pub per agent key
ls -l ~/.ssh/proton-pass
ssh-add -l -S "$HOME/.ssh/proton-pass-agent.sock"
git -C ~/.config/mise config --local core.sshCommand
git -C ~/.config/mise ls-remote origin HEAD    # authenticates as your-user
mise bootstrap services status
systemctl --user status dev.mise.proton-pass-agent.service
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
flatpak list --user --columns=application   # expect dev.zed.Zed, it.mijorus.gearlever, com.valvesoftware.Steam
mise doctor
```
