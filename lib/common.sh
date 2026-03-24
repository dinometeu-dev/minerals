#!/usr/bin/env bash

HOOKS_DIR=$(cd -- "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RUNTIME_DIR_NAME=".minerals"
LEGACY_RUNTIME_DIR_NAME=".git-jira-hooks"
CONFIG_FILE_NAME=".minerals.conf"
LEGACY_CONFIG_FILE_NAME=".git-jira-hooks.conf"
BACKUP_SUFFIX=".minerals-backup"
LEGACY_BACKUP_SUFFIX=".git-jira-hooks-backup"
MANAGED_MARKER="# Managed by Minerals"
LEGACY_MANAGED_MARKER="# Managed by git-jira-hooks"

# shellcheck source=./ui.sh
source "$HOOKS_DIR/$RUNTIME_DIR_NAME/ui.sh"

expand_path_value() {
  local raw_path=$1

  if [[ -z "$raw_path" ]]; then
    return 0
  fi

  eval "printf '%s\n' \"$raw_path\""
}

detect_repo_root() {
  local repo_root=""
  local candidate_root=""

  if repo_root=$(git rev-parse --show-toplevel 2>/dev/null); then
    printf '%s\n' "$repo_root"
    return 0
  fi

  candidate_root=$(cd -- "$HOOKS_DIR/../.." 2>/dev/null && pwd)
  if [[ -n "$candidate_root" ]]; then
    if [[ -d "$candidate_root/.git" || -f "$candidate_root/.git" ]]; then
      printf '%s\n' "$candidate_root"
      return 0
    fi

    if [[ -f "$candidate_root/$CONFIG_FILE_NAME" || -f "$candidate_root/$LEGACY_CONFIG_FILE_NAME" ]]; then
      printf '%s\n' "$candidate_root"
      return 0
    fi
  fi

  return 1
}

load_repo_hook_config() {
  REPO_ROOT=$(detect_repo_root)
  if [[ -z "${REPO_ROOT:-}" ]]; then
    print_error "Unable to detect repository root."
    exit 1
  fi

  HOOKS_CONFIG_FILE="${HOOKS_CONFIG_FILE:-$REPO_ROOT/$CONFIG_FILE_NAME}"
  if [[ ! -f "$HOOKS_CONFIG_FILE" && -f "$REPO_ROOT/$LEGACY_CONFIG_FILE_NAME" ]]; then
    HOOKS_CONFIG_FILE="$REPO_ROOT/$LEGACY_CONFIG_FILE_NAME"
  fi

  HOOK_PROJECT_DIR="."
  HOOK_STAGED_PATTERN='.*'
  HOOK_TICKET_PATTERN='[A-Za-z0-9]+-[0-9]+'
  HOOK_COMMIT_MESSAGE_PATTERN='^\[[A-Za-z0-9]+-[0-9]+\] .+'
  HOOK_ALLOW_SPECIAL_MESSAGES="true"
  HOOK_SPECIAL_MESSAGE_PREFIXES=("Merge" "Revert" "fixup!" "squash!")
  JIRA_CONFIG_FILE="$HOME/.jira_commit_config"
  HOOK_CHECK_LABELS=()
  HOOK_CHECK_COMMANDS=()

  if [[ -f "$HOOKS_CONFIG_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$HOOKS_CONFIG_FILE"
  fi

  JIRA_CONFIG_FILE=$(expand_path_value "$JIRA_CONFIG_FILE")

  if [[ "$HOOK_PROJECT_DIR" = /* ]]; then
    HOOK_PROJECT_ABS_DIR="$HOOK_PROJECT_DIR"
  else
    HOOK_PROJECT_ABS_DIR="$REPO_ROOT/$HOOK_PROJECT_DIR"
  fi
}

has_configured_checks() {
  [[ ${#HOOK_CHECK_COMMANDS[@]} -gt 0 ]]
}

has_matching_staged_changes() {
  git -C "$REPO_ROOT" diff --cached --name-only --diff-filter=ACMR | grep -Eq "${HOOK_STAGED_PATTERN}"
}

extract_ticket_id_from_branch() {
  local branch_name
  branch_name=$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD)
  printf "%s" "$branch_name" | grep -oE "$HOOK_TICKET_PATTERN" | head -n 1
}

is_special_commit_message() {
  local prefix
  for prefix in "${HOOK_SPECIAL_MESSAGE_PREFIXES[@]}"; do
    if [[ $COMMIT_MSG == "$prefix"* ]]; then
      return 0
    fi
  done

  return 1
}

run_legacy_hook_if_present() {
  local current_hook_name
  current_hook_name=$(basename "$0")
  local legacy_hook="$HOOKS_DIR/${current_hook_name}${BACKUP_SUFFIX}"
  if [[ ! -x "$legacy_hook" && -x "$HOOKS_DIR/${current_hook_name}${LEGACY_BACKUP_SUFFIX}" ]]; then
    legacy_hook="$HOOKS_DIR/${current_hook_name}${LEGACY_BACKUP_SUFFIX}"
  fi

  if [[ -x "$legacy_hook" ]]; then
    if grep -qE '_git-hook-common\.sh|_git-hook-ui\.sh|Managed by git-jira-hooks|Managed by Minerals' "$legacy_hook"; then
      return 0
    fi

    print_info "Running preserved $current_hook_name backup hook."
    "$legacy_hook" "$@"
  fi
}
