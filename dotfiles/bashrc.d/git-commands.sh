# Keys come from the Proton Pass agent; no .pub files on disk.
# shortcut: first agent key wins, set user.signingkey by hand if the vault holds separate work/personal keys.
git-work-repo-setup () {
    local key
    key=$(ssh-add -L 2>/dev/null | grep "work")
    git config user.name 'dotfiles'
    git config user.email 'you@example.com'
    git config gpg.format ssh
    [ -z "$key" ] && return
    git config user.signingkey "$key"
    git config commit.gpgsign true
    git config tag.gpgsign true
}

git-per-repo-setup () {
    local key
    key=$(ssh-add -L 2>/dev/null | grep "personal")
    git config user.name 'dotfiles'
    git config user.email 'dotfiles@example.com'
    git config gpg.format ssh
    [ -z "$key" ] && return
    git config user.signingkey "$key"
    git config commit.gpgsign true
    git config tag.gpgsign true
}
