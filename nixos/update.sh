#!/bin/bash
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

./packages/wizardchat/update.sh

nix flake update
nix flake update nixpkgs
sudo nixos-rebuild switch --flake .
