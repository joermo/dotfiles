#!/bin/bash

set -euo pipefail

FLAKE="${FLAKE:-/etc/nixos}"
HOST="${HOST:-$(hostname)}"

case "${1:-switch}" in
  update)
    # Update flake inputs
    "$FLAKE/packages/wizardchat/update.sh"
    nix flake update --flake "$FLAKE"
    ;;
  upgrade)
    # Update flake inputs and activate the new system
    "$FLAKE/packages/wizardchat/update.sh"
    nix flake update --flake "$FLAKE"
    sudo nixos-rebuild switch --flake "$FLAKE#$HOST"
    ;;
  switch)
    # Build and activate system configuration
    sudo nixos-rebuild switch --flake "$FLAKE#$HOST"
    ;;
  test)
    # Test configuration until reboot
    sudo nixos-rebuild test --flake "$FLAKE#$HOST"
    ;;
  boot)
    # Apply configuration on next boot
    sudo nixos-rebuild boot --flake "$FLAKE#$HOST"
    ;;
  home)
    # Apply Home Manager configuration
    home-manager switch --flake "$FLAKE#$USER"
    ;;
  gc)
    # Delete old generations and reclaim disk space
    nix-collect-garbage -d
    ;;
  *)
    echo "Usage: $0 {update|upgrade|switch|test|boot|home|gc}"
    exit 1
    ;;
esac
