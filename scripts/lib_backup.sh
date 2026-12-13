#!/usr/bin/env bash

get_backup_dirname() {
  printf '%s\n' "$COPY_BACKUP_SUFFIX"
}

backup_dir() {
  local source="$1" log="$2"
  local destination="$source-backup-$(get_backup_dirname)"

  if [[ -e "$destination" || -L "$destination" ]]; then
    printf '%s Backup destination already exists at %s.\n' "$ERROR" "$destination" | tee -a "$log" >&2
    return 1
  fi
  mv -T -- "$source" "$destination" 2>&1 | tee -a "$log" || return $?
  printf '%s Backed up %s to %s.\n' "$NOTE" "$source" "$destination" | tee -a "$log"
}
