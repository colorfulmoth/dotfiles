# SSH keys live only in the Proton Pass agent. Public selectors are generated
# from it by `mise run ssh-keys-sync` into ~/.ssh/proton-pass/<comment>.pub.
git-ssh-identity () {
    local name="$1" pub="$HOME/.ssh/proton-pass/$1.pub" email="${2:-}"
    if [ -z "$name" ] || [ ! -f "$pub" ]; then
        printf 'git-ssh-identity: no key %q in ~/.ssh/proton-pass (run `mise run ssh-keys-sync`)\n' "$name" >&2
        return 1
    fi
    git config user.name 'dotfiles'
    [ -n "$email" ] && git config user.email "$email"
    git config gpg.format ssh
    git config user.signingkey "$(cat "$pub")"
    git config commit.gpgsign true
    git config tag.gpgsign true
    git config core.sshCommand "ssh -o IdentityAgent=$HOME/.ssh/proton-pass-agent.sock -o IdentitiesOnly=yes -i $pub"
}
