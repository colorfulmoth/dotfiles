# dotfiles

Home setup for a Fedora desktop host, driven by [mise](https://mise.jdx.dev).
mise manages the CLI tools, the Flatpak apps (including Steam), the RPM Fusion
repos, the Proton Pass SSH-agent service, and several OS packages
(`libatomic`, `openssl3-libs`, VS Code, `mesa-va-drivers-freeworld`, and
`steam-devices`). Node is installed via mise (`lts`) as the runtime for Vite+
(`viteplus`, the `vp` command). AppImages are not managed here — [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) owns
those on each machine.

Replace `<owner>/<repo>` below with your own clone's GitHub owner and repo name.

## Fresh machine

The repo is public, so the first clone works over HTTPS without any login.
SSH to `github.com:22` is not reliable on every network, so bootstrap starts
over HTTPS and later switches the remote to SSH. A Proton Pass SSH key and its
agent are needed for the bootstrap tasks, not for the clone.

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

# Log in to the Proton Pass vault holding your SSH keys. On KDE Plasma the
# pass-cli session is stored in the desktop Secret Service (KDE Wallet) and is
# unlocked by your desktop login; no extra environment variable is needed.
mise exec github:protonpass/pass-cli@latest -- pass-cli login

# Clone + bootstrap over HTTPS.
mise bootstrap --adopt <owner>/<repo>
```

If the vault session is missing on a later run, run `pass-cli login` again
before bootstrapping. `--adopt` clones this repository to `~/.config/mise` and
applies the full bootstrap. Add `--yes` to skip confirmation prompts in
non-interactive runs.

The final bootstrap task switches the adopted repo's `origin` from HTTPS to
`git@github.com:<owner>/<repo>.git`, so later pulls need a working SSH key in
the Proton Pass agent. Bootstrap installs a managed
`~/.ssh/config.d/github.conf` that routes GitHub SSH over port 443
(`ssh.github.com:443`), which avoids timeouts on networks where port 22 is
blocked.

The managed `~/.ssh/config` already includes `~/.ssh/config.d/*.conf`.
`github.conf` is repo-managed; other files in `~/.ssh/config.d/` are left alone
unless explicitly added to the dotfiles config.

### Packages

A `pre-packages` hook adds Flathub at user scope, then installs the RPM Fusion
release RPMs by URL if they are missing; that step needs `sudo` on first run. A
final hook runs `flatpak update` and `sudo dnf update` so all remotes have fresh
metadata before packages are installed. The remaining packages are installed
with `dnf` and Flatpak, so no reboot is needed.

After the first bootstrap, open a new shell first —
`git-ssh-identity` is a shell function loaded by `~/.bashrc`, and the managed
`~/.bashrc` picks up the Proton Pass agent socket:

```sh
pass-cli login                                        # if not already logged in
systemctl --user restart dev.mise.proton-pass-agent.service
mise run bootstrap                                     # (re)generate every ~/.ssh/proton-pass/*.pub
cd ~/.config/mise
git-ssh-identity <selector> you@example.com           # bind this repo to the chosen vault key
```

Bootstrap has already switched `origin` to SSH; `git-ssh-identity` binds that
remote to the selected key and prepares SSH signing. It does not rewrite `origin`.

`git-ssh-identity <selector> <email> [display-name]` reads
`~/.ssh/proton-pass/<selector>.pub` and sets `user.signingkey` and a
`core.sshCommand` that offers only that key. The optional `display-name` sets
`user.name`; when omitted, your existing `user.name` is left unchanged. Spaces
and slashes in `<selector>` become `_` in the filename. Use a different selector
per identity — the names come from your vault key comments and nothing is
hardcoded here. Enable `commit.gpgsign` and `tag.gpgsign` yourself if you want
signed commits; the helper does not turn signing on for you.

Copy any host blocks you need into `~/.ssh/config.d/*.conf`. The repo owns the
global SSH defaults, the `Include` line, and the managed `github.conf`; other
local host files are never overwritten unless explicitly added to the dotfiles
config.

## Versions

All tools use `latest` except Node, which uses `lts` (the current long-term
support release). Different machines can resolve different versions at different
times, and that is fine. Do not commit `mise.lock`; each machine tracks its own
current versions. Use `mise upgrade` to move one machine forward.

## Updating an existing machine

First pull the current config into the adopted clone and apply it. The adopted
remote is SSH, so no login is needed — just make sure the Proton Pass agent has
the key you use (`pass-cli login` if the vault session is missing):

```sh
mise bootstrap --update
```

If the SSH pull fails with an authentication error, restart the agent and retry:
`systemctl --user restart dev.mise.proton-pass-agent.service`.

Plain `mise bootstrap` does **not** pull; without `--update` the machine keeps
using the commit it already has.

Then update packages and tools:

```sh
mise bootstrap                                         # install anything newly declared, no upgrades
mise upgrade                                           # upgrade [tools] only
mise bootstrap packages upgrade --manager dnf          # declared RPMs
mise bootstrap packages upgrade --manager flatpak-user # Zed, Gear Lever, Steam, Slack, Chrome
sudo dnf upgrade --refresh                             # remaining system RPMs
```

`mise bootstrap --upgrade` upgrades tools and all managed packages in one run;
use plain `mise bootstrap` when you only want to install what is missing. To run
the other bootstrap phases without upgrading packages, use
`mise bootstrap --upgrade --skip packages` followed by
`mise bootstrap packages apply` (installs missing packages only).

After a Fedora major-release upgrade, install the matching RPM Fusion release
RPMs — the `pre-packages` hook also does this if they are missing:

```sh
sudo dnf install \
  https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
  https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
```

## What is managed

- `mise.toml` — tools, the pre-package hooks (Flathub remote, RPM Fusion release RPMs, metadata refresh), the `libatomic`,
  `openssl3-libs`, VS Code, `mesa-va-drivers-freeworld`, and `steam-devices`
  packages via dnf (plus the VS Code repo definition), Zed, Gear Lever, Steam,
  Slack, and Google Chrome via Flathub, the Proton Pass SSH-agent user service,
  shell aliases, dotfile entries, and the `ssh-keys-sync` task (run by
  `bootstrap`) that writes one public selector per agent key into
  `~/.ssh/proton-pass/`.
- `files/microsoft.asc` — Microsoft's public signing key, deployed to
  `/etc/pki/rpm-gpg/` so dnf can verify the VS Code repo even when remote
  `gpgkey=` URLs are unavailable.
- `dotfiles/bashrc`, `dotfiles/bash_profile` — copied into `$HOME`.
- `dotfiles/bashrc.d/` — symlinked file-by-file into `~/.bashrc.d`.
- `dotfiles/ssh/config` — copied to `~/.ssh/config` (`0600`).
- `dotfiles/ssh/config.d/github.conf` — copied to `~/.ssh/config.d/github.conf` (`0600`); routes GitHub SSH over port 443.
- `dotfiles/ssh/config.d/example.conf` — a template; other files there are left alone unless explicitly managed.

Machine-local shell extras can go in `~/.bashrc.local` or `~/.bash_profile.local`;
the managed shell files source them when present.

## AppImages

No AppImage is installed or managed by mise. Gear Lever is installed as a
user-scope Flatpak and is the single place to add, update, and launch AppImages
on this machine (it generates desktop entries and app metadata for them).

## Secrets

No private keys, tokens, passphrase files, or vault session keys are stored
here. SSH private keys live in the Proton Pass vault and are exposed by the
`dev.mise.proton-pass-agent.service` user unit. The `~/.ssh/proton-pass/*.pub`
files are only public selectors copied from the agent so OpenSSH's
`IdentitiesOnly` can select an identity; no private key is ever written to disk.

`pass-cli` keeps its vault session in the desktop Secret Service (KDE Wallet on
KDE Plasma). The session is unlocked by the desktop login and is never written
to this repo. `PULUMI_CONFIG_PASSPHRASE_FILE`, when set, is only a path to a
local file outside the repo.

The public clone uses no GitHub token, and no token is kept by this setup.
Later pulls use the Proton Pass SSH agent.

## Verify

```sh
mise bootstrap --dry-run
mise bootstrap status
mise bootstrap packages status
mise bootstrap packages apply --manager dnf --dry-run
rpm -q libatomic openssl3-libs code mesa-va-drivers-freeworld steam-devices
rpm -q rpmfusion-free-release rpmfusion-nonfree-release
code --version
mise dot status
mise run ssh-keys-sync                         # one .pub per agent key
ls -l ~/.ssh/proton-pass
SSH_AUTH_SOCK="$HOME/.ssh/proton-pass-agent.sock" ssh-add -l
git -C ~/.config/mise config --local core.sshCommand
git -C ~/.config/mise remote -v                 # SSH remote switched by bootstrap
mise bootstrap services status
systemctl --user status dev.mise.proton-pass-agent.service
journalctl --user -u dev.mise.proton-pass-agent.service -n 50
flatpak list --user --columns=application   # expect dev.zed.Zed, it.mijorus.gearlever, com.valvesoftware.Steam, com.slack.Slack, com.google.Chrome
mise doctor
```

A `git ls-remote origin HEAD` through the Proton Pass agent confirms the SSH
remote works; the expected remote is `git@github.com:<owner>/<repo>.git`.
