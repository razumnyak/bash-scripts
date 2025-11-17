#!/bin/bash
# Functions configuration

# Navigate to development projects
pr () {
  if [ "$1" != "" ]; then
    cd ~/development/$1
  else
    cd ~/development
  fi
}

# Show info function
i () {
  echo '#################'
  echo '> mysql localhost access: root:root3112@localhost'
  echo '#################'
}

# Version information functions
infoVersions(){
  infoJsVersions
  infoPhpVersions
}

infoPhpVersions () {
  php7 -v | grep built | grep PHP &&
  php8 -v | grep built | grep PHP &&
  php81 -v | grep built | grep PHP &&
  php82 -v | grep built | grep PHP &&
  php83 -v | grep built | grep PHP &&
  php84 -v | grep built | grep PHP &&
  echo "Default version of php is:" &&
  php -v | grep built | grep PHP
}

infoJsVersions () {
  {echo 'node : '; node -v} | tr "\n" " " && echo ''
  {echo 'npm  : '; npm -v} | tr "\n" " " && echo ''
  {echo 'npx  : '; npx -v} | tr "\n" " " && echo ''
}
