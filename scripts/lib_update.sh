#!/usr/bin/env bash

# Fast-forward a JohnnyEn main checkout without using another configured upstream.
run_repo_update() (
  set -o pipefail
  local repo_dir="$1" origin changes log
  local repo_url="https://github.com/JohnnyEn/Hyprland-Dots.git"

  cd -- "$repo_dir" || return 1
  if [[ "$(git rev-parse --show-toplevel)" != "$(pwd -P)" ]]; then
    printf 'Run the updater from the root of a JohnnyEn/Hyprland-Dots checkout.\n' >&2
    return 1
  fi
  origin=$(git config --get remote.origin.url) || return 1
  case "${origin%.git}" in
    https://github.com/JohnnyEn/Hyprland-Dots|git@github.com:JohnnyEn/Hyprland-Dots|ssh://git@github.com/JohnnyEn/Hyprland-Dots) ;;
    *) printf 'This checkout needs JohnnyEn/Hyprland-Dots as origin for automatic repo updates.\n' >&2; return 1 ;;
  esac
  if [[ "$(git branch --show-current)" != main ]]; then
    printf 'Use Git to update your current branch, then run ./copy.sh --upgrade.\n' >&2
    return 1
  fi
  changes=$(git status --porcelain) || return 1
  if [[ -n "$changes" ]]; then
    printf 'Commit or set aside your local changes before updating main, or run ./copy.sh to install this checkout.\n' >&2
    return 1
  fi

  mkdir -p Copy-Logs || return 1
  log=$(mktemp "Copy-Logs/update-XXXXXXXX.log") || return 1
  printf 'Updating JohnnyEn/Hyprland-Dots main. See %s/%s\n' "$(pwd -P)" "$log"
  git pull --no-rebase --ff-only "$repo_url" main 2>&1 | tee -a "$log"
)
