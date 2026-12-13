#!/usr/bin/env bash

set -euo pipefail

repo_url="https://github.com/JohnnyEn/Hyprland-Dots.git"
revision_file="$HOME/.config/hypr/.dotfiles-revision"
title="JohnnyEn Hyprland-Dots"

notice() {
  printf '%s\n' "$1" >&2
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "$title" "$1" || true
  fi
}

installed=""
if [[ -f "$revision_file" ]]; then
  read -r installed <"$revision_file" || true
fi
if [[ ! "$installed" =~ ^[0-9a-f]{40}(-dirty)?$ ]]; then
  notice "Install from a JohnnyEn checkout with ./copy.sh --upgrade to record the installed revision."
  exit 1
fi
previous_revision="$installed"
installed="${installed%-dirty}"

if [[ "${1:-}" = --apply ]]; then
  revision="${2:-}"
  if [[ ! "$revision" =~ ^[0-9a-f]{40}$ ]]; then
    notice "The requested revision is invalid."
    exit 1
  fi

  checkout=$(mktemp -d)
  trap 'rm -rf -- "$checkout"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  if ! git clone --quiet --filter=blob:none --no-tags --single-branch --branch main --no-checkout "$repo_url" "$checkout"; then
    notice "Could not download JohnnyEn main. The installed configuration is still available."
    exit 1
  fi
  if ! git -C "$checkout" merge-base --is-ancestor "$revision" origin/main ||
      ! git -C "$checkout" merge-base --is-ancestor "$installed" "$revision"; then
    notice "JohnnyEn main has no fast-forward update from the installed revision. Use your checkout for this profile."
    exit 1
  fi
  git -C "$checkout" checkout --quiet --detach "$revision"
  log_dir="${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-dots"
  mkdir -p -- "$log_dir"
  log_file=$(mktemp "$log_dir/update-XXXXXXXX.log")
  if HYPRLAND_DOTS_PREVIOUS_REVISION="$previous_revision" HYPRLAND_DOTS_REVISION="$revision" \
      HYPRLAND_DOTS_LOG="$log_file" bash "$checkout/copy.sh" --upgrade --no-repo-update; then
    notice "Update applied. Log out and back in to start the new session."
  else
    status=$?
    notice "The update failed. See $log_file and the configuration backups."
    exit "$status"
  fi
  exit 0
fi

if ! remote=$(git ls-remote --exit-code "$repo_url" refs/heads/main); then
  notice "Could not check the JohnnyEn main branch."
  exit 1
fi
revision="${remote%%$'\t'*}"
if [[ "$revision" = "$installed" ]]; then
  notice "The installed revision is current."
  exit 0
fi

if ! command -v kitty >/dev/null 2>&1 || ! command -v notify-send >/dev/null 2>&1; then
  notice "Use ./update-dots.sh and ./copy.sh --upgrade from the JohnnyEn checkout."
  exit 1
fi
choice=$(notify-send --wait --action=update=Update --action=cancel=Cancel "$title" \
  "JohnnyEn main is at ${revision:0:12}. Check whether it can update this profile?") || exit 1
if [[ "$choice" = update ]]; then
  exec kitty -e bash "$(readlink -f -- "${BASH_SOURCE[0]}")" --apply "$revision"
fi
