
# Load vcs_info for version control awareness
autoload -Uz vcs_info add-zsh-hook

# Configure vcs_info styles for git
zstyle ':vcs_info:git:*' formats '%F{magenta} %b%f'
zstyle ':vcs_info:git:*' actionformats '%F{magenta} %b %F{red}[!]%f'
zstyle ':vcs_info:git:*' check-for-changes false

# Close an outstanding refresh before replacing its callback on reload.
if (( $+functions[_git_prompt_cancel] )); then
    _git_prompt_cancel
fi
typeset -g _git_prompt_fd='' _git_prompt_segment='' _git_prompt_pwd=$PWD

# Allow variable substitutions in the prompt
setopt PROMPT_SUBST
PROMPT='
%F{cyan}%~%f${_git_prompt_segment}
%F{yellow}%f  '

_git_prompt_cancel() {
    [[ -n $_git_prompt_fd ]] || return 0
    zle -F "$_git_prompt_fd" 2>/dev/null
    exec {_git_prompt_fd}<&-
    _git_prompt_fd=''
}

_git_prompt_clear() {
    _git_prompt_cancel
    _git_prompt_segment=''
}

_git_prompt_compute() {
    local segment=''
    vcs_info
    if [[ -n $vcs_info_msg_0_ ]]; then
        segment=" on ${vcs_info_msg_0_} "
        if ! git diff --quiet --ignore-submodules --cached || ! git diff-files --quiet --ignore-submodules; then
            segment+='%F{red}[!]%f '
        fi
    fi
    print -r -- "$segment"
}

_git_prompt_ready() {
    local segment
    [[ $1 == "$_git_prompt_fd" ]] || return 0
    if ! IFS= read -r -u "$1" segment; then
        _git_prompt_cancel
        return 0
    fi
    _git_prompt_cancel
    if [[ $PWD == "$_git_prompt_pwd" && $segment != "$_git_prompt_segment" ]]; then
        _git_prompt_segment=$segment
        zle reset-prompt
    fi
}

add-zsh-hook chpwd _git_prompt_clear
add-zsh-hook zshexit _git_prompt_cancel

precmd() {
    # Set tab title to the current directory name
    local dir_name=${PWD##*/}
    echo -ne "\e]1;${dir_name}\a"

    _git_prompt_cancel
    if [[ $PWD != "$_git_prompt_pwd" ]]; then
        _git_prompt_segment=''
    fi
    _git_prompt_pwd=$PWD
    if exec {_git_prompt_fd}< <(_git_prompt_compute </dev/null 2>/dev/null); then
        zle -F "$_git_prompt_fd" _git_prompt_ready || _git_prompt_cancel
    fi
}
