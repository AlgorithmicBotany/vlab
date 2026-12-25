#!/bin/sh
# installs packages for building on Ubuntu 24.04 LTS

set -eu

# required for compiling vlab base components 
base_pkgs='
  build-essential
  qt6-base-dev
  libglut-dev
  libglu1-mesa-dev
  bison
  flex
  xxd
  libreadline-dev
'

# required for building the documentation
doc_pkgs='
  texlive-latex-base
  texlive-latex-recommended
  texlive-latex-extra
  texlive-fonts-recommended
'

apt-get install $base_pkgs $doc_pkgs 
