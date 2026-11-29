# dotfiles

Fedora desktop setup driven by [mise](https://mise.jdx.dev), supporting both **standard Fedora** (`dnf`) and **Fedora Silverblue** (pure base image with zero layered RPMs + Toolbx/Distrobox for development). `config.toml` and its environment overlays are the single source of truth; no secrets or personal keys are stored in this repository.

## Prerequisites

- **Host OS:**
  - **Standard Fedora:** desktop host with `sudo` access (for RPM Fusion and `dnf`).
  - **Fedora Silverblue:** pure base image (no `sudo` or reboot required; no RPMs are layered).
- An unlocked D-Bus Secret Service (KDE Wallet on Plasma, GNOME Keyring on Silverblue).
- A Proton Pass vault containing your SSH keys (needed for SSH key sync and pushes, not for the initial public HTTPS clone).

## 1. Fresh machine

Fork or clone this repository and replace `<owner>/<repo>` below (upstream: `colorfulmoth/dotfiles`).

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

# Log in with the persistent D-Bus keyring so the vault session survives reboots.
PROTON_PASS_LINUX_KEYRING=dbus mise exec github:protonpass/pass-cli@latest -- pass-cli login

# Clone into ~/.config/mise, apply, and save this machine's variant in miserc.local.toml.
# Add `--yes` for non-interactive runs, or `--force-dotfiles` to replace default Fedora ~/.bashrc files.

# Standard Fedora (loads config.toml + config.fedora.toml + config.dev.toml):
mise -E fedora bootstrap --adopt <owner>/<repo> --save-env

# OR Fedora Silverblue (pure base host — loads config.toml + config.silverblue.toml):
mise -E silverblue bootstrap --adopt <owner>/<repo> --save-env
```

No reboot is needed on either variant. `--save-env` records your chosen variant in gitignored `~/.config/mise/miserc.local.toml`, so later `mise bootstrap` commands select it automatically without `-E`.

## 2. First shell after bootstrap

Open a new shell so the managed `~/.bashrc` loads, then switch the adopted checkout to SSH (if you plan to push) and bind a Git identity:

```sh
ls ~/.ssh/proton-pass   # list available key selectors (use the filename without .pub)

cd ~/.config/mise
git remote set-url origin git@github.com:<owner>/<repo>.git
git-ssh-identity <selector> <email> ["Display Name"]
```

`git-ssh-identity` binds `~/.ssh/proton-pass/<selector>.pub`, configures SSH auth through the Proton Pass agent, and enables SSH commit signing (`tag.gpgsign` remains opt-in). See [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md) for details.

## 3. Toolbx / Distrobox dev workflow (Silverblue)

On Silverblue, the host stays a pure base image (desktop Flatpaks, dotfiles, `starship`, `eza`, and the Proton Pass SSH agent). Because Toolbx and Distrobox share `$HOME`, install the dev toolchain from `config.dev.toml` inside your container:

```sh
# Inside your Toolbx or Distrobox container:
sudo dnf install -y libatomic   # required by mise-managed Node
mise -E dev install
```

To make `-E dev` automatic inside containers, add `export MISE_ENV=dev` inside your container environment or guard it in `~/.bashrc.local` on `/run/.containerenv`.

## Day-to-day commands

`mise bootstrap` configures Flathub and updates user Flatpaks, but never runs OS updates—keep OS upgrades explicit (`sudo dnf upgrade --refresh` on standard Fedora; `rpm-ostree upgrade` or GNOME Software on Silverblue).

| Command | Purpose |
| --- | --- |
| `mise bootstrap` | Apply local config changes (updates user Flatpaks and installs missing items for the saved variant) |
| `mise bootstrap --update` | Pull latest commits in `~/.config/mise`, then apply |
| `mise bootstrap --upgrade` | Upgrade mise-managed tools and all declared packages |
| `mise upgrade` | Upgrade mise-managed CLI tools only (tools track `latest` except Node `lts`; do not commit `mise.lock`) |
| `mise dot apply` | Apply edits under `dotfiles/` without running full bootstrap |
| `mise bootstrap --skip packages` | Run bootstrap without package hooks or installs |
| `mise bootstrap --dry-run` | Preview what bootstrap would change |
| `mise bootstrap status` | Inspect current state of every bootstrap section |
| `mise config ls` | Confirm which base and variant config files are active |
| `mise doctor` | Check mise health and environment |

## Customizing this template

- **Host core & Flatpaks:** Edit `config.toml` (shared by all variants). AppImages are managed outside this repo via Gear Lever.
- **Dev CLI toolchain:** Edit `config.dev.toml` (loaded automatically on `fedora`, or via `-E dev` in Toolbx/Distrobox).
- **Variant overlays:** Edit `config.fedora.toml` (mutable Fedora `dnf` packages, RPM Fusion, AMD VA-API) or `config.silverblue.toml` (Silverblue-only Flatpaks).
- **Dotfiles:** Edit files under `dotfiles/`—never the live copies in `$HOME`—then run `mise dot apply`.
- **Machine-local overrides (never overwritten):**
  - `~/.config/mise/miserc.local.toml` (saved environment selection, gitignored)
  - `~/.bashrc.local` (sourced last in `~/.bashrc`)
  - `~/.bash_profile.local`
  - `~/.ssh/config.d/*.conf` (any file not declared in `config.toml`)

## Layout & further reading

| Path | Purpose |
| --- | --- |
| `config.toml` | Shared userspace base (core tools, env, Flathub + Flatpaks, agent service, dotfiles, aliases, tasks) |
| `config.dev.toml` | Development CLI toolchain (auto-loaded on `fedora`; used via `-E dev` in Toolbx/Distrobox) |
| `config.fedora.toml` | Standard Fedora overlay (RPM Fusion hook, VS Code repo, `dnf:` packages) |
| `config.silverblue.toml` | Fedora Silverblue overlay (`system_packages.ostree = "error"` guardrail, VS Code Flatpak) |
| `miserc.toml` | Environment sets (`fedora = ["fedora", "dev"]`, `silverblue = ["silverblue"]`) |
| `dotfiles/` | Managed shell and SSH config sources |
| `files/microsoft.asc` | Bundled Microsoft RPM signing key for `config.fedora.toml` |
| [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md) | Proton Pass SSH agent, D-Bus keyring, `ssh-keys-sync`, `git-ssh-identity`, and SSH config |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Verification commands, common fixes, and Fedora major-upgrade notes |
