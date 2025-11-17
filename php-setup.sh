#!/bin/bash
# PHP and Composer specific configuration

# Brew software installation function
softwareBrewInstall() {
  brew install librdkafka
  brew install rabbitmq-c
  pecl8 install rdkafka librabbitmq amqp xdebug grpc
  pecl81 install librabbitmq amqp xdebug grpc  # rdkafka
  pecl82 install librabbitmq amqp xdebug grpc  # rdkafka
  pecl83 install rdkafka librabbitmq amqp xdebug grpc
  pecl84 install librabbitmq amqp xdebug grpc  # rdkafka
  pecl7 install rdkafka librabbitmq amqp xdebug grpc
}

# Update brew links for PHP versions
updateBrewLinks () {
  # Get current PHP versions installed
  export PHP_VERSION_74=$(ls $(brew --prefix)/Cellar/php@7.4/)
  export PHP_VERSION_80=$(ls $(brew --prefix)/Cellar/php@8.0/)
  export PHP_VERSION_81=$(ls $(brew --prefix)/Cellar/php@8.1/)
  export PHP_VERSION_82=$(ls $(brew --prefix)/Cellar/php@8.2/)
  export PHP_VERSION_83=$(ls $(brew --prefix)/Cellar/php@8.3/)
  export PHP_VERSION_84=$(ls $(brew --prefix)/Cellar/php/)
  export NODE_VERSION_24=$(ls $(brew --prefix)/Cellar/node/)

  # Display version information
  echo "\r\n"
  echo "  PHP_VERSION_74=$PHP_VERSION_74"
  echo "  PHP_VERSION_80=$PHP_VERSION_80"
  echo "  PHP_VERSION_81=$PHP_VERSION_81" 
  echo "  PHP_VERSION_82=$PHP_VERSION_82"
  echo "  PHP_VERSION_83=$PHP_VERSION_83"
  echo "  PHP_VERSION_84=$PHP_VERSION_84"
  echo "  NODE_VERSION_24=$NODE_VERSION_24\r\n \r\n If you agree with that information, please continue..\r\n"

  echo "Remove aliases for php, pecl, node, npm, npx:"
  sudo rm -rf $(brew --prefix)/bin/{php,php7,php8,php81,php82,php83,php84,pecl,pecl7,pecl8,pecl81,pecl82,pecl83,pecl84,node,npm,npx}

  echo "Create new aliases for php, pecl, node, npm, npx:"
  sudo ln -s $(brew --prefix)/Cellar/php@7.4/${PHP_VERSION_74}/bin/php $(brew --prefix)/bin/php7
  sudo ln -s $(brew --prefix)/Cellar/php@7.4/${PHP_VERSION_74}/bin/pecl $(brew --prefix)/bin/pecl7
  sudo ln -s $(brew --prefix)/Cellar/php@8.0/${PHP_VERSION_80}/bin/php $(brew --prefix)/bin/php8
  sudo ln -s $(brew --prefix)/Cellar/php@8.0/${PHP_VERSION_80}/bin/pecl $(brew --prefix)/bin/pecl8
  sudo ln -s $(brew --prefix)/Cellar/php@8.1/${PHP_VERSION_81}/bin/php $(brew --prefix)/bin/php81
  sudo ln -s $(brew --prefix)/Cellar/php@8.1/${PHP_VERSION_81}/bin/pecl $(brew --prefix)/bin/pecl81
  sudo ln -s $(brew --prefix)/Cellar/php@8.2/${PHP_VERSION_82}/bin/php $(brew --prefix)/bin/php82
  sudo ln -s $(brew --prefix)/Cellar/php@8.2/${PHP_VERSION_82}/bin/pecl $(brew --prefix)/bin/pecl82
  sudo ln -s $(brew --prefix)/Cellar/php@8.3/${PHP_VERSION_83}/bin/php $(brew --prefix)/bin/php83
  sudo ln -s $(brew --prefix)/Cellar/php@8.3/${PHP_VERSION_83}/bin/pecl $(brew --prefix)/bin/pecl83
  sudo ln -s $(brew --prefix)/Cellar/php/${PHP_VERSION_84}/bin/php $(brew --prefix)/bin/php84
  sudo ln -s $(brew --prefix)/Cellar/php/${PHP_VERSION_84}/bin/pecl $(brew --prefix)/bin/pecl84
  sudo ln -s $(brew --prefix)/Cellar/php/${PHP_VERSION_83}/bin/php $(brew --prefix)/bin/php
  sudo ln -s $(brew --prefix)/Cellar/php/${PHP_VERSION_83}/bin/pecl $(brew --prefix)/bin/pecl
  sudo ln -s $(brew --prefix)/Cellar/node/${NODE_VERSION_24}/bin/node $(brew --prefix)/bin/node
  sudo ln -s $(brew --prefix)/Cellar/node/${NODE_VERSION_24}/bin/npm $(brew --prefix)/bin/npm
  sudo ln -s $(brew --prefix)/Cellar/node/${NODE_VERSION_24}/bin/npx $(brew --prefix)/bin/npx

  echo "Success update;"
}