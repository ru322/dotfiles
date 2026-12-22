function dotfiles_init_starship --description 'Initialize starship with SSH profile detection'
    status is-interactive; or return
    test "$TERM" != dumb; or return
    command -q starship; or return

    set -l config_home "$HOME/.config"
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        set config_home "$XDG_CONFIG_HOME"
    end
    if test -f "$config_home/starship.toml"
        set -gx STARSHIP_CONFIG "$config_home/starship.toml"
    end

    if set -q SSH_CONNECTION; or set -q SSH_CLIENT; or set -q SSH_TTY
        starship init fish --print-full-init \
            | string replace ' prompt --terminal-width=' ' prompt --profile ssh --terminal-width=' \
            | source
    else
        starship init fish | source
    end
end
