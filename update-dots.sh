#!/usr/bin/env bash

set -e

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/scripts/lib_update.sh"

read -r -p "Update this checkout from JohnnyEn/Hyprland-Dots main? [y/N] " answer || exit 0
case "$answer" in
  [Yy]|[Yy][Ee][Ss]) run_repo_update "$script_dir" ;;
  *) exit 0 ;;
esac
printf 'Run ./copy.sh --upgrade to apply the updated dotfiles.\n'
