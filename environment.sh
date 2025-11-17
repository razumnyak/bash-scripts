#!/bin/bash
# Environment variables configuration

# Locale settings
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8

# Development environment
export BRANCH=master
export EDITOR=code
export VISUAL="$EDITOR"
export PYTHON=$(which python3)

# Conda configuration
__conda_setup="$('/Users/devmozg/anaconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/Users/devmozg/anaconda3/etc/profile.d/conda.sh" ]; then
        . "/Users/devmozg/anaconda3/etc/profile.d/conda.sh"
    else
        export PATH="/Users/devmozg/anaconda3/bin:$PATH"
    fi
fi
unset __conda_setup