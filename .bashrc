# $HOME/.bashrc
# Personal Bash config used mostly in Ubuntu and Apple Terminal

# # To manage it later:
# Unload (disable auto-mount)
# launchctl bootout gui/$(id -u)/com.metachron.nas-automount
#
# # Reload after editing the plist or script
# launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.metachron.nas-automount.plist
#
# # Check logs
# cat ~/Library/Logs/nas-automount.log



# If not running interactively, exit script
case $- in
    *i*) ;;
      *) return;;
esac

# bash-completion Mac/Linux:
if hash brew 2>/dev/null; then
    if [ -f $(brew --prefix)/etc/bash_completion ]; then
        . $(brew --prefix)/etc/bash_completion
    fi
else
    [ -f /etc/profile.d/bash-completion ] && source /etc/profile.d/bash-completion
fi

set completion-ignore-case on

# Make sure files are NOT world readable
umask 077

export EDITOR=vim
export DISPLAY=:0.0

#################
# History Files #
#################
HISTCONTROL=ignoredups:ignorespace
shopt -s histappend
export HISTFILE="$HOME/.bash_history"
export HISTSIZE=1000
export HISTFILESIZE=1000

##################
# X Window Title #
##################
PROMPT_COMMAND='echo -ne "\033]0;${USER}@${HOSTNAME%%.*}:${PWD/$HOME/~}\007"'

#############
#  Prompts  #
#############
NORMAL="\[\033[00m\]"
BLACK="\[\033[0;30m\]"
GREY="\[\033[01;30m\]"
RED="\[\033[01;31m\]"
GREEN="\[\033[0;32m\]"
BROWN="\[\033[0;33m\]"
YELLOW="\[\033[1;33m\]"
BLUE="\[\033[0;34m\]"
PURPLE="\[\033[0;35m\]"
CYAN="\[\033[0;36m\]"
LGREY="\[\033[0;37m\]"
WHITE="\[\033[1;37m\]"

PS1="${NORMAL}\u@\h ${GREEN}\t ${RED}\$ ${NORMAL}"

# The default for PS2 is > which may be mistaken for a re-direct
export PS2="\\"

###########
# Aliases #
###########
if [ -x /usr/bin/dircolors ]; then
    # https://geoff.greer.fm/lscolors/
    export LS_COLORS="di=34:ln=1;36:so=32;47:pi=1;33:ex=1;35:bd=32:cd=32:su=32:sg=32:tw=32:ow=32"
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
else
    # Color mode for Mac Terminal
    export CLICOLOR=1
    export LSCOLORS=exGxchDxFxcxcxcxcxcxcx
fi

alias ll='ls -alFh'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
alias r='R'
alias sl='screen -list'
alias scan='sudo arp-scan --interface=en0 --localnet'
alias drun='DOCKER_DEFAULT_PLATFORM=linux/x86_64 docker run -it -w /root/downloads -v /Users/cory/Downloads/:/root/downloads'
#alias brew='env PATH="${PATH//$(pyenv root)\/shims:/}" brew'
alias intel-download='python3 /opt/intel/openvino/deployment_tools/tools/model_downloader/downloader.py -o ~/models --name'
alias oclogin='oc login https://api.cisco-t3-ai-pod.lab.t3norcal.com:6443 -u aiadmin1 -p GroupWare95008'
alias ologtunnel='ssh -N -D 1080 olog'
alias ologchrome='open -na "Google Chrome" --args --user-data-dir="/Users/cory/Library/Application Support/Google/Chrome-Olog" --proxy-server="socks5://localhost:1080"'
alias tvpn='ssh -t olog sudo systemctl start trace3-vpn'

##############
# Path Setup #
##############
# include in path if directory is found
path_update(){
    if [ -d "$1" ] && [ ! $(echo $PATH | grep $1) ] ; then
        PATH="$1:$PATH"
    fi
}

path_update "/usr/local/bin"
path_update "/usr/local/sbin"
path_update "/usr/local/opt/tcl-tk/bin"
path_update "$HOME/scripts"
path_update "$HOME/bin"
path_update "$HOME/.local/bin"
path_update "$HOME/.pyenv/bin"
path_update "$HOME/Library/Android/sdk/platform-tools"
path_update "/Applications/Docker.app/Contents/Resources/bin"
path_update "/Users/cory/.cargo/bin"
path_update "/usr/local/opt/gnu-sed/libexec/gnubin"
#path_update "/usr/local/anaconda3/bin"

unset -f path_update

if command -v pyenv 1>/dev/null 2>&1; then
  #export LDFLAGS="-L/usr/local/opt/tcl-tk/lib"
  #export CPPFLAGS="-I/usr/local/opt/tcl-tk/include"
  #export PKG_CONFIG_PATH="/usr/local/opt/tcl-tk/lib/pkgconfig"
  #export CFLAGS="-I$(brew --prefix tcl-tk)/include"
  #export PYTHON_CONFIGURE_OPTS="--with-tcltk-includes='-I$(brew --prefix tcl-tk)/include' --with-tcltk-libs='-L$(brew --prefix tcl-tk)/lib -ltcl8.5 -ltk8.5'"
  eval "$(pyenv init - bash)"
fi

####################
# Export Variables #
####################
export PS1 PS2 PATH

# Include this in your shell *rc file (e.g. .bashrc, .zshrc, etc).
# Update the folder name to your convention. 
# This uses venv as the virtual environment name, but if you use .venv, change it in the script.


# Auto-activate virtual environment for any project with a venv directory
function chpwd(){
    # Function to find venv directory in current path or parent directories
    find_venv(){
        local dir="$PWD"
        while [[ "$dir" != "/" ]]; do
            if [[ -d "$dir/.venv" && -f "$dir/.venv/bin/activate" ]]; then
                echo "$dir/.venv"
                return 0
            fi
            dir="$(dirname "$dir")"
        done
        return 1
    }
    
    venv_path=$(find_venv)
    
    if [[ -n "$venv_path" ]]; then
        # We found a venv, check if it's already active
        if [[ "$VIRTUAL_ENV" != "$venv_path" ]]; then
            # Deactivate current venv if different
            if [[ -n "$VIRTUAL_ENV" ]]; then
                deactivate
            fi
            # Activate the found venv
            source "$venv_path/bin/activate"
            local project_name=$(basename "$(dirname "$venv_path")")
            echo "✅ Activated virtual environment for: $project_name"
        fi
    else
        # No venv found, deactivate if we have one active
        if [[ -n "$VIRTUAL_ENV" ]]; then
            local project_name=$(basename "$(dirname "$VIRTUAL_ENV")")
            deactivate
            echo "�� Deactivated virtual environment for: $project_name"
        fi
    fi
}

HOMEBREW_NO_ENV_HINTS=1

# Fix OSC 11 background-color-query escape leaking into prompts
# (affects gh, and other Charm/Bubbletea/termenv-based CLIs when they
# don't fully consume the terminal's reply before returning control)
export COLORFGBG="15;0"

# Per-machine additions (optional, not version controlled).
# Sourced last so anything in this shared base can be overridden. Missing file
# is silently ignored. The base .bashrc is the canonical unified config; most
# machines need no .local additions.
[ -f ~/.bashrc.local ] && source ~/.bashrc.local
