# SSH keys live only in the Proton Pass agent. Public selectors are generated
# from it by `mise run ssh-keys-sync` into ~/.ssh/proton-pass/<comment>.pub.
git-ssh-identity () {
    local name="${1:-}" email="${2:-}" pub
    pub="$HOME/.ssh/proton-pass/$(printf '%s' "$name" | tr ' /' '__').pub"
    if [ -z "$name" ] || [ -z "$email" ] || [ ! -f "$pub" ]; then
        printf 'git-ssh-identity: need a key name, an email, and a matching ~/.ssh/proton-pass/<name>.pub (spaces and slashes become _; run `mise run ssh-keys-sync`)\n' >&2
        return 1
    fi
    git config user.name 'dotfiles'
    git config user.email "$email"
    git config gpg.format ssh
    git config user.signingkey "$(cat "$pub")"
    git config commit.gpgsign true
    git config tag.gpgsign true
    git config core.sshCommand "ssh -o IdentityAgent=\"$HOME/.ssh/proton-pass-agent.sock\" -o IdentitiesOnly=yes -i \"$pub\""
}
