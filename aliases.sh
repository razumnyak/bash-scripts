#!/bin/bash
# Aliases configuration

# Oh-my-zsh aliases
alias zshconfig="mate ~/.zshrc"
alias ohmyzsh="mate ~/.oh-my-zsh"

# Kubernetes
alias k=kubectl

# Docker and Docker Compose
(( ${+commands[docker-compose]} )) && dccmd='docker-compose' || dccmd='docker compose'

alias ddc="docker-compose"
alias docker-compose="$dccmd"
alias dco="$dccmd"
alias dcb="$dccmd build"
alias dce="$dccmd exec"
alias dcps="$dccmd ps"
alias dcrestart="$dccmd restart"
alias dcrm="$dccmd rm"
alias dcr="$dccmd run"
alias dcstop="$dccmd stop"
alias dcup="$dccmd up"
alias dcupb="$dccmd up --build"
alias dcupd="$dccmd up -d"
alias dcupdb="$dccmd up -d --build"
alias dcdn="$dccmd down"
alias dcl="$dccmd logs"
alias dclf="$dccmd logs -f"
alias dcpull="$dccmd pull"
alias dcstart="$dccmd start"
alias dck="$dccmd kill"

# PHP Artisan
alias pa="php artisan"
alias pa7="php7 artisan"

# PHP Composer aliases
alias composer84="php84 $(which composer)"
alias composer83="php83 $(which composer)"
alias composer82="php82 $(which composer)"
alias composer81="php81 $(which composer)"
alias composer8="php8 $(which composer)"
alias composer7="php74 $(which composer)"

# Cloud SQL Proxy (removing duplicate)
alias cloud_sql_proxy="~/cloud-sql-proxy"

# Custom script
alias zipToTxt="~/bashscript/zipTotxt.sh"