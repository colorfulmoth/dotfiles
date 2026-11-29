# SSH keys live only in the Proton Pass agent. Public selectors are generated
# from it by `mise run ssh-keys-sync` into ~/.ssh/proton-pass/<comment>.pub.
git-ssh-identity () {
    local selector="${1:-}" email="${2:-}" display_name="${3:-}" pub
    pub="$HOME/.ssh/proton-pass/$(printf '%s' "$selector" | tr ' /' '__').pub"
    if [ -z "$selector" ] || [ -z "$email" ] || [ ! -f "$pub" ]; then
        printf 'git-ssh-identity: need a selector, an email, and a matching ~/.ssh/proton-pass/<selector>.pub (spaces and slashes become _; run `mise run ssh-keys-sync`)\n' >&2
        return 1
    fi
    [ -z "$display_name" ] || git config user.name "$display_name"
    git config user.email "$email"
    git config gpg.format ssh
    git config user.signingkey "$(cat "$pub")"
    git config gpg.ssh.program "$HOME/.local/bin/ssh-keygen-protonpass"
    git config core.sshCommand "ssh -o IdentityAgent=\"$HOME/.ssh/proton-pass-agent.sock\" -o IdentitiesOnly=yes -i \"$pub\""
    git config commit.gpgsign true
}
