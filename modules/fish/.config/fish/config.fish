# fish, to try next to zsh: the aliases and tools of ~/.zshrc that carry over.
# Try it with `fish`, adopt it with `chsh -s /usr/bin/fish`.
# Machine-specific settings go in ~/.config/fish/local.fish (not versioned).

set -gx EDITOR nvim
set -gx SUDO_EDITOR nvim
# vim as man's pager only when it starts, as in .zshrc
if vim --version >/dev/null 2>&1
    set -gx MANPAGER "vim +MANPAGER --not-a-term -"
else
    set -e MANPAGER
end
set -gx PAGER less
set -gx TMPDIR /var/tmp
set -gx DOTFILES_DIR $HOME/Documents/programming/github-noforest/dotfiles
fish_add_path -g $HOME/.local/bin

status is-interactive; or return

set -g fish_greeting
# Under Omarchy the colours follow its theme, as in .zshrc. local.fish can set
# them back.
if test -d /usr/share/omarchy
    set -gx BAT_THEME ansi
else if type -q vivid
    set -gx LS_COLORS (vivid generate dracula)
end

# Abbreviations rather than aliases: fish expands them on the command line, so
# the history keeps the real command.
abbr -a nv nvim
abbr -a py python3
abbr -a lg lazygit
abbr -a sn shutdown now
abbr -a rb reboot
abbr -a dotfiles cd $DOTFILES_DIR
abbr -a dotgit git -C $DOTFILES_DIR

alias dot "$DOTFILES_DIR/dot"
alias rm "rm -i"
alias cat bat
alias du "dust -r"
alias grep "grep --color"
alias l "eza -l --icons --git --group-directories-first"
alias ls l
alias ll l
alias la "eza -al --git --group-directories-first --icons=always"
alias lt "eza --tree --level=2 --icons --git"
alias yz y
type -q omarchy-system-lock; and alias lock omarchy-system-lock

# Omarchy (omarchy-mac): a reset copies its defaults through the dotfiles
# links into the repository. Turn those links into copies first, as .zshrc
# does. `dot link omarchy-mac` links them again.
if type -q omarchy
    function omarchy
        switch "$argv[1] $argv[2]"
            case 'reinstall*' 'refresh hyprland' 'refresh config'
                omarchy-unlink-dotfiles; or return
        end
        command omarchy $argv
    end
end

# yazi, then cd to where it was left (same as y() in .zshrc)
function y
    set -l tmp (mktemp -t yazi-cwd.XXXXXX)
    yazi $argv --cwd-file=$tmp
    set -l cwd (command cat -- $tmp)
    if test -n "$cwd" -a -d "$cwd" -a "$cwd" != "$PWD"
        builtin cd -- $cwd
    end
    rm -f -- $tmp
end

# git modif and git lastpull, from the git() wrapper of .zshrc
function git
    switch "$argv[1]"
        case modif
            command git diff --stat HEAD~1 HEAD
        case lastpull
            command git log '@{1}..@{0}' --pretty=format:'%C(yellow)%h%Creset - %C(blue)%an%Creset, %C(magenta)%ar%Creset : %s'
        case '*'
            command git $argv
    end
end

type -q zoxide; and zoxide init fish | source
type -q fzf; and fzf --fish | source
if type -q starship
    set -gx STARSHIP_CONFIG $HOME/.config/starship/customstarship.toml
    test -d /usr/share/omarchy; and set -gx STARSHIP_CONFIG $HOME/.config/starship/omarchy.toml
    starship init fish | source
end

test -r ~/.config/fish/local.fish; and source ~/.config/fish/local.fish
