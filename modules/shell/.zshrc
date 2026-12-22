setopt prompt_subst
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
autoload bashcompinit && bashcompinit
autoload -Uz compinit
# The full check (compaudit, a rebuilt dump) once a day, the saved dump
# otherwise: about 70 ms per shell.
fresh=(~/.zcompdump(N.mh-24))
if (( $#fresh )); then compinit -C; else compinit; fi
unset fresh

# history setup
HISTFILE=$HOME/.zhistory
SAVEHIST=1000
HISTSIZE=1200   # above SAVEHIST, or hist_expire_dups_first cannot drop duplicates first
setopt share_history 
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify


# Omarchy sets TERMINAL to xdg-terminal-exec for its session, which follows
# the terminal picked in its menu.
export TERMINAL=${TERMINAL:-ghostty}
# Generating a locale takes root: on a machine without en_US, naming it anyway
# makes bash, perl and python complain at every start.
if locale -a 2>/dev/null | command grep -qiE '^en_US\.utf-?8$'; then
    export LC_ALL=en_US.UTF-8 LC_TIME=en_US.UTF-8
else
    export LC_ALL=C.UTF-8 LC_TIME=C.UTF-8
fi
export VIMPAGER_VIM=vim
# export VIMPAGER_OPTIONS="--cmd 'set mouse=a'"
# vimpager only exists in the AUR. git runs $PAGER without checking it, so on a
# machine without vimpager `git log` died with "unable to execute pager".
# Both run vim, and a vim that does not start (none on a stock Ubuntu, a build
# whose libperl went with a perl update) left man and git log with only its
# error: less takes over then.
if vim --version >/dev/null 2>&1; then
  # vim's :MANPAGER, replaced by modules/vim/.vim/plugin/manpager.vim
  export MANPAGER="vim +MANPAGER --not-a-term -"
  (( $+commands[vimpager] )) && export PAGER="vimpager" || export PAGER="less"
else
  unset MANPAGER
  export PAGER="less"
fi
# export JAVA_HOME=/usr/lib/jvm/java-21-openjdk
export RAINFROG_CONFIG=~/.config/rainfrog


# Under Omarchy (/usr/share/omarchy) the shell takes the colours of the
# current theme: no LS_COLORS, bat in the terminal's palette, and Omarchy's
# prompt (starship/omarchy.toml, further down). ~/.zshrc.local can go back
# to the fixed colours, see examples/zshrc.local.
if [[ -d /usr/share/omarchy ]]; then
    export BAT_THEME=ansi
elif (( $+commands[vivid] )); then
    # Colours for eza, tree, etc... (perfect for purple)
    export LS_COLORS="$(vivid generate dracula)"
fi



# The clone of packages/arch/manual.md, else the Arch package (the Mac), else
# the Debian one.
for f in ~/.zsh/zsh-autosuggestions /usr/share/zsh/plugins/zsh-autosuggestions \
         /usr/share/zsh-autosuggestions; do
    [[ -r $f/zsh-autosuggestions.zsh ]] && { source $f/zsh-autosuggestions.zsh; break }
done
unset f


# export PATH="/sbin:$PATH"
# Each nested shell (every tmux pane) prepends the same entries again: keep the
# first of each.
typeset -U path
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PYENV_ROOT/shims:$PATH"
export GOPATH="$HOME/.local/share/go"
export PATH="$PATH:$GOPATH/bin"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.atuin/bin:$PATH"
export PATH="$HOME/go/bin:$PATH"
export TODO_DB_PATH=$HOME/.config/td/todo.json
export PATH="$HOME/.pyenv/versions/3.11.11/bin:$PATH"
# The systemd user unit of OpenSSH names its socket ssh-agent.socket on Arch and
# openssh_agent on Ubuntu. Pointing at the wrong one fails silently: ssh finds no
# agent, AddKeysToAgent adds nothing, and the passphrase is asked on every pull.
for s in "$XDG_RUNTIME_DIR/ssh-agent.socket" "$XDG_RUNTIME_DIR/openssh_agent"; do
    [ -S "$s" ] && export SSH_AUTH_SOCK="$s" && break
done
unset s
# pyenv installs itself in ~, and only on some machines
if (( $+commands[pyenv] )); then
    # --path is part of init - since pyenv 2.3, and the rehash init runs took
    # 0.2 s of every start: pyenv's pip hook rehashes after an install.
    eval "$(pyenv init - --no-rehash zsh)"
fi
# Below the PATH lines: on Ubuntu nvim is in ~/.local/bin.
for e in nvim vim vi nano; do
    (( $+commands[$e] )) && { export EDITOR=$e SUDO_EDITOR=$e; break }
done
unset e
# AUR python packages must build against the system python, not pyenv's
alias paru='PATH=/usr/bin:$PATH paru'
alias yay='PATH=/usr/bin:$PATH yay'


# Installed by dot system-apply, so absent without root
(( $+commands[vlc-resume] )) && alias vlc="vlc-resume"
# alias pdftoimage="pdftoppm"
alias pdf2image="pdftoppm"
alias pdf2ocr="ocrmypdf -l fra+eng"
(( $+commands[pdf] )) && alias okular="pdf"  # NOTE: script located at /usr/local/bin/pdf
alias sudo='sudo '
alias nv='nvim'
alias sn='shutdown now'
alias rb='reboot'
alias rm="rm -i"
# A function: an alias takes no arguments, "$1" "$2" expanded to two empty ones.
# Ubuntu ships delta, not diff-so-fancy.
diffu() {
    if (( $+commands[diff-so-fancy] )); then diff -u "$@" | diff-so-fancy
    elif (( $+commands[delta] )); then diff -u "$@" | delta
    else diff -u --color=auto "$@"; fi
}
alias clang14=/usr/lib/llvm14/bin/clang
if (( $+commands[omarchy-system-lock] )); then
    alias lock=omarchy-system-lock
else
    alias lock='xset s activate'
fi


alias py="python3"
alias todo="td"
# The modern replacements shadow a standard command only where they are
# installed. One alias per line: scripts/audit-usage.sh reads them.
if (( $+commands[bat] )); then
    alias cat=bat
fi
# alias less="bat --paging always"
if (( $+commands[dust] )); then
    alias du="dust -r"
fi
alias yzai="y"
alias yz="y"
# alias ya="y"
alias grep="grep --color"

if (( $+commands[eza] )); then
    alias l="eza -l --icons --git --group-directories-first"
    alias ls="l"
    alias la='eza -al --git --group-directories-first --icons=always'
    alias lt="eza --tree --level=2 --icons --git"
else
    alias l="ls -lh"
    alias ls="ls --color=auto"
    alias la="ls -lAh"
fi
alias ll="l"

# ~~~~~~~(becoming obsolete)~~~~~~~~~~~
alias "ls -ll"="ll"
alias "ls -la"="la"
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."
alias ......="cd ../../../../.."

alias lg="lazygit"

# # OLD bare repository, kept intact as an archive.
# # Still browsable: `dotfiles log`, `dotfiles show HEAD:.zshrc`…
# alias dotfiles='git --git-dir=$HOME/.dotfiles_old/ --work-tree=$HOME'

# New repository and its CLI (see $DOTFILES_DIR/README.md)
# Found from this file, a link into the repository, wherever it was cloned.
export DOTFILES_DIR=${${(%):-%x}:A:h:h:h}
[[ -x $DOTFILES_DIR/dot ]] || DOTFILES_DIR="$HOME/Documents/programming/github-noforest/dotfiles"
alias dotfiles="cd $DOTFILES_DIR"
alias dot="$DOTFILES_DIR/dot"
alias dotgit="git -C $DOTFILES_DIR"



# emacs keymap, to avoid entering vi normal mode. Must come before the bindkey
# lines: with EDITOR=nvim inherited, zsh starts in viins and they would land there
bindkey -e
bindkey "^[[3~" delete-char
bindkey "^[[1;3D" backward-word    # Alt + left arrow
bindkey "^[[1;3C" forward-word     # Alt + right arrow
bindkey "^[[1;5D" backward-word    # Ctrl + left arrow
bindkey "^[[1;5C" forward-word     # Ctrl + right arrow


# fuzzy search in every folder, hidden ones included

# fuzzy_cd() {
#     local dir
#     dir=$(find "$HOME" -type d ! -path '*/.*' -print 2>/dev/null \
#         | fzf \
#               --height=40% \
#               --bind 'ctrl-h:reload(find . -type d -print 2>/dev/null)' \
#               --bind 'esc:abort' \
#               --header 'Ctrl-H: to include hidden folders') || return
#     cd "$dir" || return
# }


# # for zsh
# bindkey -s '^f' 'fuzzy_cd\n'

git() {
  # Without git-graph (cargo only, not packaged on Ubuntu) glog falls through to
  # the last branch, where git finds the plain `glog` alias of git's config.
  if [[ "$1" == "glog" ]] && (( $+commands[git-graph] )); then
    shift
    # command git-graph --format "$(echo "%h \033[90m%ad\033[0m \033[34m%an\033[0m →  %s")" 
    
    # with a line break 
    # command git-graph --format "$(echo "%h \033[90m%ad\033[0m \033[34m%an\033[0m \033[31m→ \033[0m %s%n ")"    

    # without a line break 
    command git-graph --format "$(echo "%h \033[90m%ad\033[0m \033[34m%an\033[0m \033[31m→ \033[0m %s%n")"    
  elif [[ "$1" == "modif" ]]; then
    command git diff --stat HEAD~1 HEAD
  elif [[ "$1" == "lastpull" ]]; then
      command git log @{1}..@{0} --pretty=format:'%C(yellow)%h%Creset - %C(blue)%an%Creset, %C(magenta)%ar%Creset : %s'
      #              HEAD-1..HEAD
  else
    command git "$@"
  fi
}

# NOTE: GSL_PATH, the enseirb project paths and the course completions
#       are specific to this machine → ~/.zshrc.local (not versioned, sourced at the end of the file)

# ========= alacritty terminal in the same directory as the last terminal used
export TERMINAL_LAST_DIR="$HOME"

update_last_dir() {
    # A full or read-only home must not print an error at every cd
    { echo "$PWD" > "$HOME/.last_dir" } 2>/dev/null
}

chpwd() {
    # The directories that trigger `td` are set in ~/.zshrc.local
    # through the TD_AUTO_DIRS array (empty by default).
    local d
    for d in ${TD_AUTO_DIRS[@]:-}; do
        [[ "$PWD" == "$d" ]] && { td; break; }
    done
    update_last_dir;
}  # Called automatically after every `cd`

# Load the last directory at startup
if [ -f "$HOME/.last_dir" ]; then
    export TERMINAL_LAST_DIR="$(<"$HOME/.last_dir")"
fi


# setopt IGNORE_EOF

# function confirm-exit() {
#     if [[ -z $BUFFER ]]; then
#         echo -n "Are you sure you want to quit? (y/N)"
#         if read -q; then
#             echo
#             exit
#         else
#             echo
#             zle redisplay
#         fi
#     else
#         zle delete-char-or-list
#     fi
# }
#
# zle -N confirm-exit
# bindkey '^D' confirm-exit


# if [[ "$XDG_SESSION_TYPE" == "x11" ]]; then
#     alias firefox='firefox -P default-release'
# elif [[ "$XDG_SESSION_TYPE" == "wayland" ]]; then
#     alias firefox='firefox -P hyprland'
# fi



(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
(( $+commands[atuin] )) && eval "$(atuin init zsh --disable-up-arrow)"
if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
else
    PROMPT='[%n@%m] %1~ :: $(git branch --show-current 2>/dev/null)> '
fi
# export STARSHIP_CONFIG=~/.config/starship/customstarship_purple.toml
export STARSHIP_CONFIG=~/.config/starship/customstarship.toml
# Under Omarchy, its own prompt plus the venv, a detached commit and the
# duration of slow commands. ANSI colours, so it follows the theme.
[[ -d /usr/share/omarchy ]] && export STARSHIP_CONFIG=~/.config/starship/omarchy.toml
# Flat prompt on Ubuntu, no powerline segments. starship_ubuntu_2_lines.toml
# puts the cursor on its own line.
grep -qx 'ID=ubuntu' /etc/os-release 2>/dev/null && export STARSHIP_CONFIG=~/.config/starship/starship_ubuntu_1_line.toml
# export STARSHIP_CONFIG=~/.config/starship/starship.toml
# export STARSHIP_CONFIG=~/.config/starship/templateFromInternet.toml

ZSH_AUTOSUGGEST_MANUAL_REBIND=0

# precmd() {
#   echo -ne "\033]0;Alacritty: ${PWD/#$HOME/~}\007"
# }

# if ps -p $(ps -o ppid= -p $$) | grep -q alacritty; then
#     precmd() {
#         echo -ne "\033]0;Alacritty: ${PWD/#$HOME/~}\007"
#     }
# fi

# if [[ -n "$ALACRITTY_WINDOW_ID" ]]; then
#     nvim() {
#         echo -ne "\033]0;nvim: ${PWD/#$HOME/~}\007"
#         command nvim "$@"
#         echo -ne "\033]0;Alacritty: ${PWD/#$HOME/~}\007"
#     }
#
# precmd() {
#     echo -ne "\033]0;Alacritty: ${PWD/#$HOME/~}\007"
# }
# fi

# Window title: the terminal's name and the current path.
# Inside tmux the shell only gives the path, and tmux puts the name in front
# (set-titles-string in ~/.tmux.conf). The shell cannot name the terminal there:
# its environment is that of the terminal the tmux server was started from, so
# a session started in alacritty and attached from ghostty said "Alacritty".
if [[ -n "$TMUX" ]]; then
    precmd() {
        echo -ne "\033]0;${PWD/#$HOME/~}\007"
    }
elif [[ -n "$ALACRITTY_WINDOW_ID" ]]; then
    precmd() {
        # Sets the alacritty window title to the current path
        echo -ne "\033]0;Alacritty: ${PWD/#$HOME/~}\007"
    }
fi


function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    # A bar cursor while yazi runs, except on Ubuntu: see the Alt+E binding in
    # ~/.tmux.conf.
    local bar=
    [[ -n "$TMUX" ]] && ! grep -qx 'ID=ubuntu' /etc/os-release 2>/dev/null && bar=1
    [[ -n "$bar" ]] && tmux set -p cursor-style bar
    yazi "$@" --cwd-file="$tmp"
    [[ -n "$bar" ]] && tmux set -pu cursor-style
    # yazi writes a VFS url (trash:///, remote://...) when you quit from one,
    # and those are not directories the shell can cd into
    if cwd="$(command cat -- "$tmp")" && [ -d "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

image() {
    qimgv "$@" > /dev/null 2>&1 &
}

# images (any format ImageMagick can read) -> a single PDF
# the trailing .pdf is optional: without it, the first input name is reused
# knobs: IMAGETOPDF_MAXPX (long edge cap), _QUALITY, _PAGESIZE
image2pdf() {
    local usage="usage: image2pdf <images...> [output.pdf]"
    (( $# < 1 )) && { echo "$usage" >&2; return 1; }
    local maxpx=${IMAGETOPDF_MAXPX:-2200} q=${IMAGETOPDF_QUALITY:-88}
    local page=${IMAGETOPDF_PAGESIZE:-A4}
    local out tmp i=0 f dst
    if [[ "${@[-1]:l}" == *.pdf ]]; then
        out="${@[-1]}"
        set -- "${@[1,-2]}"
        (( $# < 1 )) && { echo "$usage" >&2; return 1; }
    else
        out="${1:r}.pdf"
        # img2pdf overwrites without asking, and this name was never typed
        [[ -e "$out" ]] && { echo "image2pdf: $out already exists, name the output explicitly" >&2; return 1; }
    fi
    tmp=$(mktemp -d)
    for f; do
        # already a jpg/png within the cap: embed it untouched, no re-encoding
        if [[ "${f:l}" == (*.jpg|*.jpeg|*.png) ]] &&
           (( $(magick identify -format '%[fx:max(w,h)]' "$f" 2>/dev/null || echo 0) <= maxpx )); then
            cp "$f" "$tmp/$(printf %04d $i).${f:e}"
        elif [[ $(magick "$f" -format %A info: 2>/dev/null) == (True|Blend) ]]; then
            dst="$tmp/$(printf %04d $i).png"          # transparency -> lossless
            magick "$f" -auto-orient -resize "${maxpx}x${maxpx}>" "$dst" \
                || { rm -rf "$tmp"; return 1 }
        else
            dst="$tmp/$(printf %04d $i).jpg"
            magick "$f" -auto-orient -resize "${maxpx}x${maxpx}>" -quality $q "$dst" \
                || { rm -rf "$tmp"; return 1 }
        fi
        (( i++ ))
    done
    # without --pagesize, img2pdf maps 1px to 1pt and yields a 42-inch page
    command img2pdf --fit into --pagesize "$page" "$tmp"/* -o "$out" && rm -rf "$tmp"
}

# images (any format ImageMagick can read, HEIC included) -> one <name>.jpg each,
# resized to fit mail attachments
# knobs: IMAGETOJPG_MAXPX (long edge cap), _QUALITY
image2jpg() {
    (( $# < 1 )) && { echo "usage: image2jpg <images...>" >&2; return 1; }
    local maxpx=${IMAGETOJPG_MAXPX:-2000} q=${IMAGETOJPG_QUALITY:-85} f out
    for f; do
        out="${f:r}.jpg"
        [[ -e "$out" ]] && { echo "image2jpg: $out already exists, skipped" >&2; continue; }
        magick "$f" -auto-orient -resize "${maxpx}x${maxpx}>" -quality $q "$out" &&
            echo "$out ($(command du -h "$out" | cut -f1))"
    done
}

# videos (any format ffmpeg can read) -> H.265 + AAC, one <name>_compressed file each
# .mkv stays .mkv to keep every audio and subtitle track, anything else becomes
# .mp4 (video + audio), which plays everywhere
# knobs: COMPRESSVIDEO_CRF (higher = smaller, 23-28 is sane), _PRESET (slower = smaller)
compressvideo() {
    (( $# < 1 )) && { echo "usage: compressvideo <videos...>" >&2; return 1; }
    local crf=${COMPRESSVIDEO_CRF:-28} preset=${COMPRESSVIDEO_PRESET:-medium}
    local f out before after
    local -a streams
    for f; do
        if [[ "${f:l}" == *.mkv ]]; then
            out="${f:r}_compressed.mkv"
            streams=(-map 0 -c copy)
        else
            out="${f:r}_compressed.mp4"
            # hvc1 tag: without it, Apple players refuse H.265 in mp4
            streams=(-map 0:v:0 -map '0:a?' -tag:v hvc1 -movflags +faststart)
        fi
        # checked here: ffmpeg -n refuses to overwrite but still exits 0
        [[ -e "$out" ]] && { echo "compressvideo: $out already exists, skipped" >&2; continue; }
        # the scale keeps sizes even, which x265 requires
        ffmpeg -hide_banner -loglevel error -stats -n -i "$f" "${streams[@]}" \
            -vf 'scale=trunc(iw/2)*2:trunc(ih/2)*2' \
            -c:v libx265 -crf "$crf" -preset "$preset" -x265-params log-level=error \
            -c:a aac -b:a 128k "$out" || { echo "compressvideo: $f failed" >&2; continue; }
        before=$(stat -c %s "$f") after=$(stat -c %s "$out")
        printf '%s: %s -> %s (%d%%)\n' "$out" "$(numfmt --to=iec "$before")" \
            "$(numfmt --to=iec "$after")" $(( after * 100 / before ))
    done
}

# shadow img2pdf in favour of image2pdf (which calls it via "command img2pdf")
img2pdf() {
    print -u2 "img2pdf is shadowed: use \"image2pdf <images...> <output.pdf>\"."
    print -u2 "It also handles heic/webp/avif/raw, and leaves jpg/png untouched."
    print -u2 "For the raw tool anyway: command img2pdf $*"
    return 1
}

#################################################################
# Omarchy (omarchy-mac): a reset copies its defaults through the dotfiles links
# into the repository. Turn those links into copies first,
# `dot link omarchy-mac` links them again.
if (( $+commands[omarchy] )); then
    omarchy() {
        case "$1 $2" in
            reinstall*|"refresh hyprland"|"refresh config") omarchy-unlink-dotfiles || return ;;
        esac
        command omarchy "$@"
    }
fi

#################################################################
# config for tmux

# export TERM="tmux-256color"
export TERM="xterm-256color"
export COLORTERM=truecolor

# if [[ -z $TMUX ]] && [[ -z $DISPLAY ]]; then
#    exec tmux
# fi

# A pane keeps the display of whoever created it: in a server started from an
# SSH login, okular, libreoffice and what yazi opens failed with "Failed to open
# display" even when typed in a ghostty on the desktop. tmux's
# update-environment does not help: it only rewrites the session's environment
# when a client attaches, so a pane created before that never sees the change,
# and the session keeps the last client's values after that client detaches
# (a session left with -DISPLAY by an SSH attach while the only client left was
# the desktop's). Before each command, the display is taken from the client
# the user is typing in instead: the desktop's gives :0, an SSH one gives none,
# which keeps nvim and tmux-clip copying through OSC 52 to the machine the user
# is sitting at.
# The XDG_* session variables follow too (tmux's update-environment lists them
# as per-client as well): a pane born over SSH has XDG_SESSION_TYPE=tty and no
# XDG_CURRENT_DESKTOP, from which Qt and LibreOffice pick X11 and their
# desktop-less look even with the Wayland socket at hand.
# XDG_DATA_DIRS is taken when the client has it, never removed: no pane had
# one, so xdg-open from yazi or nvim could not see the .desktop files of snaps
# under /var/lib/snapd/desktop, and an HTML file went to Brave instead of the
# Firefox snap that mimeapps.list names.
# PULSE_SERVER follows the same way: ~/.zshenv sets it in an SSH login to the
# socket forwarded from the machine the user came from, and a server started
# there kept it after that SSH session ended, so mpv from yazi on the desktop
# got "Connection refused" from the dead socket and exited with no sound. The
# desktop's client has none, which leaves mpv on the local PipeWire.
# A program keeps what it was started with: a yazi or nvim started before the
# client changed, or in a shell that predates this hook, still has no display.
if [[ -n ${TMUX-} ]]; then
    _tmux_client_display() {
        local pid=$(tmux display-message -p '#{client_pid}' 2>/dev/null) var
        [[ -n $pid && -r /proc/$pid/environ ]] || return
        unset DISPLAY WAYLAND_DISPLAY XAUTHORITY \
            XDG_SESSION_TYPE XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP PULSE_SERVER
        for var in ${(0)"$(</proc/$pid/environ)"}; do
            [[ $var == (DISPLAY|WAYLAND_DISPLAY|XAUTHORITY|XDG_SESSION_TYPE|XDG_CURRENT_DESKTOP|XDG_SESSION_DESKTOP|XDG_DATA_DIRS|PULSE_SERVER)=* ]] &&
                export "$var"
        done
        return 0
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook preexec _tmux_client_display
fi


#################################################################


# BEGIN opam configuration
# This is useful if you're using opam as it adds:
#   - the correct directories to the PATH
#   - auto-completion for the opam binary
# This section can be safely removed at any time if needed.
[[ ! -r "$HOME/.opam/opam-init/init.zsh" ]] || source "$HOME/.opam/opam-init/init.zsh" > /dev/null 2> /dev/null
# END opam configuration


#################################################################
# Settings specific to THIS machine, never versioned.
# Project paths, school variables, local completions, TD_AUTO_DIRS…
# See examples/zshrc.local in the repository for a template.
#################################################################
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
export TMPDIR="/var/tmp"
