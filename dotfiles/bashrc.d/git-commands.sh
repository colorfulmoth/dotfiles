git-work-repo-setup () {
    git config user.name 'dotfiles'
    git config user.email 'you@example.com'
    git config user.signingkey ~/.ssh/work.pub
}

git-per-repo-setup () {
    git config user.name 'dotfiles'
    git config user.email 'dotfiles@example.com'
    git config user.signingkey ~/.ssh/personal.pub
}
