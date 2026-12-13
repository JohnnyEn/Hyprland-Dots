#!/usr/bin/env bash
# Copy helpers split into phases to keep copy.sh lean.

copy_phase1() {
  local log="$1"
  local dirs="fastfetch kitty rofi swaync"
  for DIR2 in $dirs; do
    local DIRPATH="$HOME/.config/$DIR2"
    if [ -d "$DIRPATH" ]; then
      while true; do
        printf "\n${INFO:-[INFO]} Found ${YELLOW:-}$DIR2${RESET:-} config found in ~/.config/\n"
        echo -n "${CAT:-[ACTION]} Do you want to replace ${YELLOW:-}$DIR2${RESET:-} config? (y/n): "
        read DIR1_CHOICE
        case "$DIR1_CHOICE" in
        [Yy]*)
          BACKUP_DIR=$(get_backup_dirname)
          backup_dir "$DIRPATH" "$log"
          cp -r "config/$DIR2" "$HOME/.config/$DIR2" 2>&1 | tee -a "$log"
          echo -e "${OK:-[OK]} - Replaced $DIR2 with new configuration." 2>&1 | tee -a "$log"
          if [ "$DIR2" = "rofi" ]; then
            if [ -d "$DIRPATH-backup-$BACKUP_DIR/themes" ]; then
              for file in "$DIRPATH-backup-$BACKUP_DIR/themes"/*; do
                [ -e "$file" ] || continue
                cp -n "$file" "$HOME/.config/rofi/themes/" >>"$log" 2>&1 || true
              done || true
            fi
            if [ -f "$DIRPATH-backup-$BACKUP_DIR/0-shared-fonts.rasi" ]; then
              cp "$DIRPATH-backup-$BACKUP_DIR/0-shared-fonts.rasi" "$HOME/.config/rofi/0-shared-fonts.rasi" >>"$log" 2>&1
            fi
          fi
          break
          ;;
        [Nn]*)
          echo -e "${NOTE:-[NOTE]} - Skipping ${YELLOW:-}$DIR2${RESET:-}" 2>&1 | tee -a "$log"
          break
          ;;
        *) echo -e "${WARN:-[WARN]} - Invalid choice. Please enter Y or N." ;;
        esac
      done
    else
      cp -r "config/$DIR2" "$HOME/.config/$DIR2" 2>&1 | tee -a "$log"
      echo -e "${OK:-[OK]} - Copy completed for ${YELLOW:-}$DIR2${RESET:-}" 2>&1 | tee -a "$log"
    fi
  done
}

copy_waybar() {
  local log="$1"
  local source="config/waybar"
  local destination="$HOME/.config/waybar"
  local entry link answer directory path name old_root target relative previous_entry

  for entry in config style.css; do
    if [[ ! -L "$source/$entry" || ! -f "$source/$entry" ]]; then
      printf '%s Waybar default %s has no valid target.\n' "$ERROR" "$source/$entry" | tee -a "$log" >&2
      return 1
    fi
    link=$(readlink -- "$source/$entry")
    if [[ "$link" = /* ]]; then
      printf '%s Waybar default %s must have a relative target.\n' "$ERROR" "$source/$entry" | tee -a "$log" >&2
      return 1
    fi
  done

  if [[ -d "$destination" ]]; then
    while true; do
      read -r -p "$CAT Do you want to replace Waybar config files? (y/n): " answer || return 1
      case "$answer" in
        [Yy]*) break ;;
        [Nn]*)
          for entry in config style.css; do
            [[ -f "$destination/$entry" ]] && continue
            if [[ "$entry" = config && -f "$destination/config.jsonc" ]]; then
              ln -sfnT -- config.jsonc "$destination/config"
              continue
            fi
            link=$(readlink -- "$source/$entry")
            if [[ ! -f "$destination/$link" ]]; then
              mkdir -p -- "$(dirname -- "$destination/$link")"
              cp -p --remove-destination -- "$source/$link" "$destination/$link"
            fi
            ln -sfnT -- "$link" "$destination/$entry"
            printf '%s Restored the default target for Waybar %s.\n' "$WARN" "$entry" | tee -a "$log"
          done
          return 0
          ;;
        *) printf '%s Enter y or n.\n' "$WARN" ;;
      esac
    done

    for directory in configs style; do
      for path in "$destination/$directory/"*; do
        [[ -e "$path" ]] || continue
        name=${path##*/}
        if [[ ! -e "$source/$directory/$name" && ! -L "$source/$directory/$name" ]]; then
          cp -a -- "$path" "$source/$directory/"
        fi
      done
    done
    if [[ -f "$destination/UserModules" ]]; then
      cp -p -- "$destination/UserModules" "$source/UserModules"
    fi

    old_root=$(realpath -e -- "$destination")
    for entry in config style.css; do
      previous_entry="$destination/$entry"
      if [[ "$entry" = config && ! -f "$previous_entry" && -f "$destination/config.jsonc" ]]; then
        cp -p --remove-destination -- "$destination/config.jsonc" "$source/config.jsonc"
        ln -sfnT -- config.jsonc "$source/config"
        continue
      fi
      [[ -f "$previous_entry" ]] || continue
      target=$(realpath -e -- "$previous_entry")
      if [[ ! -L "$previous_entry" ]]; then
        cp -p --remove-destination -- "$target" "$source/$entry"
      elif [[ "$target" != "$old_root/"* ]]; then
        link=$(readlink -- "$previous_entry")
        ln -sfnT -- "$link" "$source/$entry"
      else
        relative=${target#"$old_root"/}
        if [[ "$relative" = config || "$relative" = style.css ]]; then
          cp -p --remove-destination -- "$target" "$source/$entry"
        else
          mkdir -p -- "$(dirname -- "$source/$relative")"
          cp -p --remove-destination -- "$target" "$source/$relative"
          ln -sfnT -- "$relative" "$source/$entry"
        fi
      fi
    done

    backup_dir "$destination" "$log"
  fi

  cp -a -- "$source" "$destination" 2>&1 | tee -a "$log"
  if [[ ! -f "$destination/config" || ! -f "$destination/style.css" ]]; then
    printf '%s Installed Waybar config or style has no valid target.\n' "$ERROR" | tee -a "$log" >&2
    return 1
  fi
}

copy_phase2() {
  local log="$1"
  local DIR="btop cava hypr Kvantum qt5ct qt6ct swappy wallust wlogout"
  for DIR_NAME in $DIR; do
    local DIRPATH="$HOME/.config/$DIR_NAME"
    if [ ! -d "config/$DIR_NAME" ]; then
      echo "${ERROR:-[ERROR]} - Directory config/$DIR_NAME does not exist to copy." 2>&1 | tee -a "$log"
      return 1
    fi
    if [ -d "$DIRPATH" ]; then
      echo -e "\n${NOTE:-[NOTE]} - Config for ${YELLOW:-}$DIR_NAME${RESET:-} found, attempting to back up."
      backup_dir "$DIRPATH" "$log"
    fi
    cp -r "config/$DIR_NAME/" "$HOME/.config/$DIR_NAME" 2>&1 | tee -a "$log"
    echo "${OK:-[OK]} - Copy of config for ${YELLOW:-}$DIR_NAME${RESET:-} completed!" 2>&1 | tee -a "$log"
  done
  install_terminal_configs "$log"
}

# Retain compatible assets from the backup created by this run.
restore_hypr_assets() {
  local log="$1"
  local express_mode="$2"
  local hypr_dir="$HOME/.config/hypr"
  local backup="$hypr_dir-backup-$(get_backup_dirname)"
  local asset

  [[ -d "$backup" ]] || return 0
  if [[ -f "$backup/.initial_startup_done" && -f "$backup/hyprland.lua" ]]; then
    cp -p -- "$backup/.initial_startup_done" "$hypr_dir/" 2>&1 | tee -a "$log"
  fi
  [[ "$express_mode" -eq 0 ]] || return 0

  for asset in animations wallpaper_effects; do
    if [[ -d "$backup/$asset" ]]; then
      cp -a -- "$backup/$asset/." "$hypr_dir/$asset/" 2>&1 | tee -a "$log"
    fi
  done
}

restore_user_configs() {
  local log="$1"
  local express_mode="$2"
  local hypr_dir="$HOME/.config/hypr"
  local backup="$hypr_dir-backup-$(get_backup_dirname)"
  local answer

  [[ -d "$backup" ]] || return 0
  if [[ -f "$backup/hyprland.conf" && ! -f "$backup/hyprland.lua" ]]; then
    printf '%s Legacy Hyprlang configuration is available at %s. See README.md for manual migration.\n' "$WARN" "$backup" | tee -a "$log"
    return 0
  fi

  [[ -d "$backup/UserConfigs" && "$express_mode" -eq 0 ]] || return 0
  if read -r -p "$CAT Restore the previous Lua UserConfigs directory? (Y/n): " answer &&
      [[ "$answer" != [Nn]* ]]; then
    cp -a -- "$backup/UserConfigs/." "$hypr_dir/UserConfigs/" 2>&1 | tee -a "$log"
    printf '%s Restored UserConfigs from %s.\n' "$OK" "$backup" | tee -a "$log"
  fi
}

restore_user_scripts() {
  local log="$1"
  local express_mode="$2"

  local DIRSHPATH="$HOME/.config/hypr"
  local BACKUP_DIR
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_DIR_PATH_S="$DIRSHPATH-backup-$BACKUP_DIR/UserScripts"
  local SCRIPTS_TO_RESTORE=("RofiBeats.sh" "Weather.py" "Weather.sh")

  if [ -d "$BACKUP_DIR_PATH_S" ] && [ "$express_mode" -eq 1 ]; then
    echo "${NOTE:-[NOTE]} Express mode: skipping UserScripts restoration prompts." 2>&1 | tee -a "$log"
    return
  fi

  if [ -d "$BACKUP_DIR_PATH_S" ] && [ "$express_mode" -eq 0 ]; then
    echo -e "${NOTE:-[NOTE]} Restoring previous ${MAGENTA:-}User-Scripts${RESET:-}..." 2>&1 | tee -a "$log"

    for SCRIPT_NAME in "${SCRIPTS_TO_RESTORE[@]}"; do
      local BACKUP_SCRIPT="$BACKUP_DIR_PATH_S/$SCRIPT_NAME"
      if [ -f "$BACKUP_SCRIPT" ]; then
        printf "\n${INFO:-[INFO]} Found ${YELLOW:-}$SCRIPT_NAME${RESET:-} in hypr backup...\n"
        read -r -p "${CAT:-[ACTION]} Do you want to restore ${YELLOW:-}$SCRIPT_NAME${RESET:-} from backup? (y/N): " script_restore

        if [[ "$script_restore" == [Yy]* ]]; then
          if cp "$BACKUP_SCRIPT" "$DIRSHPATH/UserScripts/$SCRIPT_NAME"; then
            echo "${OK:-[OK]} - $SCRIPT_NAME restored!" 2>&1 | tee -a "$log"
          else
            echo "${ERROR:-[ERROR]} - Failed to restore $SCRIPT_NAME!" 2>&1 | tee -a "$log"
          fi
        else
          echo "${NOTE:-[NOTE]} - Skipped restoring $SCRIPT_NAME." 2>&1 | tee -a "$log"
        fi
      fi
    done
  fi
}

restore_hypr_files() {
  local log="$1"
  local express_mode="$2"

  local DIRPATH="$HOME/.config/hypr"
  local BACKUP_DIR
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_DIR_PATH_F="$DIRPATH-backup-$BACKUP_DIR"
  local FILES_2_RESTORE=("hyprlock.conf" "hypridle.conf")

  if [ -d "$BACKUP_DIR_PATH_F" ] && [ "$express_mode" -eq 1 ]; then
    echo "${NOTE:-[NOTE]} Express mode: skipping individual hypr file restoration prompts." 2>&1 | tee -a "$log"
    return
  fi

  if [ -d "$BACKUP_DIR_PATH_F" ] && [ "$express_mode" -eq 0 ]; then
    echo -e "${NOTE:-[NOTE]} Restoring some files in ${MAGENTA:-}$HOME/.config/hypr directory${RESET:-}..." 2>&1 | tee -a "$log"

    for FILE_RESTORE in "${FILES_2_RESTORE[@]}"; do
      local BACKUP_FILE="$BACKUP_DIR_PATH_F/$FILE_RESTORE"
      if [ -f "$BACKUP_FILE" ]; then
        echo -e "\n${INFO:-[INFO]} Found ${YELLOW:-}$FILE_RESTORE${RESET:-} in hypr backup..."
        read -r -p "${CAT:-[ACTION]} Do you want to restore ${YELLOW:-}$FILE_RESTORE${RESET:-} from backup? (y/N): " file2restore

        if [[ "$file2restore" == [Yy]* ]]; then
          if cp "$BACKUP_FILE" "$DIRPATH/$FILE_RESTORE"; then
            echo "${OK:-[OK]} - $FILE_RESTORE restored!" 2>&1 | tee -a "$log"
          else
            echo "${ERROR:-[ERROR]} - Failed to restore $FILE_RESTORE!" 2>&1 | tee -a "$log"
          fi
        else
          echo "${NOTE:-[NOTE]} - Skipped restoring $FILE_RESTORE." 2>&1 | tee -a "$log"
        fi
      else
        echo "${ERROR:-[ERROR]} - Backup file $BACKUP_FILE does not exist." 2>&1 | tee -a "$log"
      fi
    done
  fi
}
