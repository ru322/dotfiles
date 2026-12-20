function gcd
    set -l dir (ghq list -p | fzf); and cd $dir
end
