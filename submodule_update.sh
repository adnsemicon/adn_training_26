#!/bin/bash

sm_update() {
  cd  submodule/$1
  git checkout main
  git pull
  git pull
  cd  ../..
}

git submodule deinit -f --all
rm -rf .gtihub
rm -rf Makefile

git submodule update --init

sm_update adn_apb
sm_update adn_common
sm_update adn_uart

cp -r submodule/adn_common/.github .

cp submodule/adn_common/Makefile .


