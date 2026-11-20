# Keys come from the Proton Pass agent; no .pub files on disk.
# shortcut: first agent key wins, set user.signingkey by hand if the vault holds separate work/personal keys.
git-work-repo-setup () {
    git config user.name 'dotfiles'
    git config user.email 'you@example.com'
    git config gpg.format ssh
    git config user.signingkey "$(ssh-add -L 2>/dev/null | head -n 1)"
}

git-per-repo-setup () {
    git config user.name 'dotfiles'
    git config user.email 'dotfiles@example.com'
    git config gpg.format ssh
    git config user.signingkey "$(ssh-add -L 2>/dev/null | head -n 1)"
}
