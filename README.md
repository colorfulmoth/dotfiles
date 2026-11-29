# dotfiles

Fedora desktop setup driven by [mise](https://mise.jdx.dev). `mise.toml` is the single source of truth for tools, packages, hooks, user services, dotfiles, aliases, and tasks; no secrets or personal keys are stored in this repository.

## Prerequisites

- Fedora desktop host with `sudo` access (for RPM Fusion and `dnf`).
- An unlocked D-Bus Secret Service (KDE Wallet on Plasma).
- A Proton Pass vault containing your SSH keys (needed for SSH key sync and pushes, not for the initial public HTTPS clone).

## 1. Fresh machine

Fork or clone this repository and replace `<owner>/<repo>` below (upstream: `colorfulmoth/dotfiles`).

```sh
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
mise self-update

# Log in with the persistent D-Bus keyring so the vault session survives reboots.
PROTON_PASS_LINUX_KEYRING=dbus mise exec github:protonpass/pass-cli@latest -- pass-cli login

# Clone into ~/.config/mise and apply packages, services, tools, dotfiles, and tasks.
# Add `--yes` for non-interactive runs, or `--force-dotfiles` to replace default Fedora ~/.bashrc files.
mise bootstrap --adopt <owner>/<repo>
```

No reboot is needed after the first bootstrap.

## 2. First shell after bootstrap

Open a new shell so the managed `~/.bashrc` loads, then switch the adopted checkout to SSH (if you plan to push) and bind a Git identity:

```sh
ls ~/.ssh/proton-pass   # list available key selectors (use the filename without .pub)

cd ~/.config/mise
git remote set-url origin git@github.com:<owner>/<repo>.git
git-ssh-identity <selector> <email> ["Display Name"]
```

`git-ssh-identity` binds `~/.ssh/proton-pass/<selector>.pub`, configures SSH auth through the Proton Pass agent, and enables SSH commit signing (`tag.gpgsign` remains opt-in). See [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md) for details.

## Day-to-day commands

| Command | Purpose |
| --- | --- |
| `mise bootstrap` | Apply local `mise.toml` changes (updates system RPMs and user Flatpaks in `pre-packages`, then installs missing items) |
| `mise bootstrap --update` | Pull latest commits in `~/.config/mise`, then apply |
| `mise bootstrap --upgrade` | Upgrade mise-managed tools and all declared packages |
| `mise upgrade` | Upgrade mise-managed CLI tools only (tools track `latest` except Node `lts`; do not commit `mise.lock`) |
| `mise dot apply` | Apply edits under `dotfiles/` without running full bootstrap |
| `mise bootstrap --skip packages` | Run bootstrap without `dnf`/Flatpak hooks or package installs |
| `mise bootstrap --dry-run` | Preview what bootstrap would change |
| `mise bootstrap status` | Inspect current state of every bootstrap section |
| `mise doctor` | Check mise health and environment |

## Customizing this template

- **Tools & packages:** `mise.toml` separates core template requirements from `# Hardware-specific` (AMD VA-API) and `# Personal` tools/apps. Swap or trim those sections, then run `mise bootstrap`. AppImages are managed outside this repo via Gear Lever.
- **Dotfiles:** Edit files under `dotfiles/`—never the live copies in `$HOME`—then run `mise dot apply`.
- **Machine-local overrides (never overwritten):**
  - `~/.bashrc.local` (sourced last in `~/.bashrc`)
  - `~/.bash_profile.local`
  - `~/.ssh/config.d/*.conf` (any file not declared in `mise.toml`)

## Layout & further reading

| Path | Purpose |
| --- | --- |
| `mise.toml` | Authoritative config (tools, env, hooks, packages, services, dotfiles, aliases, tasks) |
| `dotfiles/` | Managed shell and SSH config sources |
| `files/microsoft.asc` | Bundled Microsoft RPM signing key for the VS Code repo |
| [docs/ssh-and-secrets.md](docs/ssh-and-secrets.md) | Proton Pass SSH agent, D-Bus keyring, `ssh-keys-sync`, `git-ssh-identity`, and SSH config |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Verification commands, common fixes, and Fedora major-upgrade notes |
