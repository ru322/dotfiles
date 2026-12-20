if status is-interactive
    set -g fish_greeting

    abbr --add --set-cursor=% -- gc 'git commit -m "%"'
    abbr --add -- lg lazygit
    abbr --add -- sp spotify_player
    abbr --add -- lv 'NVIM_APPNAME=lazyvim nvim'
    abbr --add -- nd 'nix develop'

    # Ctrl+Backspaceで単語単位に削除
    # 端末によって Ctrl+Backspace の送信値が異なるため両方に対応
    bind \b backward-kill-word
    bind \e\x7f backward-kill-word
end
