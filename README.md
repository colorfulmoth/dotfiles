# <owner>/<repo>

Home setup for Bluefin/Fedora, driven entirely by [mise](https://mise.jdx.dev).
Nothing here needs a traditional package manager beyond what mise calls itself.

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

Once the first run succeeds, commit the generated `mise.lock` for reproducibility:

```sh
cd ~/.config/mise
git add mise.lock
git commit -m "Lock tool versions"
git push
```

## What is managed

- `mise.toml` — tools, Zed via Flathub, the Proton Pass SSH-agent user service,
  shell aliases, and dotfile entries.
- `dotfiles/bashrc`, `dotfiles/bash_profile` — copied into `$HOME`.
- `dotfiles/bashrc.d/` — symlinked file-by-file into `~/.bashrc.d`.
- `dotfiles/ssh/config` — copied to `~/.ssh/config` (`0600`).
- `dotfiles/ssh/config.d/example.conf` — a template; other files there are left alone.

Machine-local shell extras can go in `~/.bashrc.local` or `~/.bash_profile.local`;
the managed shell files source them when present.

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
flatpak list --user --columns=application
mise doctor
```
