#!/usr/bin/env bash

print_setup_jira_usage() {
  cat <<EOF
Usage:
  ${APP_NAME} setup-jira [options]

Options:
  --target PATH       Target git repository (default: current directory)
  --jira-config PATH  Jira credentials file path
  --email VALUE       Jira account email
  --api-key VALUE     Jira API token
  --instance VALUE    Jira site name without .atlassian.net
  -h, --help          Show this help

Examples:
  ${APP_NAME} setup-jira --target /path/to/repo
  ${APP_NAME} setup-jira --email me@example.com --instance myteam
EOF
}

resolve_jira_config_path() {
  local repo_root=$1
  local config_file="$repo_root/.minerals.conf"
  if [[ ! -f "$config_file" && -f "$repo_root/.git-jira-hooks.conf" ]]; then
    config_file="$repo_root/.git-jira-hooks.conf"
  fi
  local jira_config_file="$HOME/.jira_commit_config"

  if [[ -f "$config_file" ]]; then
    # shellcheck disable=SC1090
    source "$config_file"
    jira_config_file="${JIRA_CONFIG_FILE:-$jira_config_file}"
  fi

  jira_config_file=$(eval "printf '%s\n' \"$jira_config_file\"")

  printf '%s\n' "$jira_config_file"
}

prompt_if_empty() {
  local current_value=$1
  local prompt_label=$2
  local silent=${3:-false}

  if [[ -n "$current_value" ]]; then
    printf '%s' "$current_value"
    return 0
  fi

  if [[ ! -t 0 ]]; then
    print_error "Missing required value: $prompt_label"
    exit 1
  fi

  local entered_value
  if [[ $silent == 'true' ]]; then
    read -r -s -p "$prompt_label: " entered_value
    printf '\n' >&2
  else
    read -r -p "$prompt_label: " entered_value
  fi

  printf '%s' "$entered_value"
}

setup_jira_command() {
  local target_repo
  target_repo=$(pwd)
  local jira_config_file=""
  local jira_email=""
  local jira_api_key=""
  local jira_instance=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --target)
        target_repo=$2
        shift 2
        ;;
      --jira-config)
        jira_config_file=$2
        shift 2
        ;;
      --email)
        jira_email=$2
        shift 2
        ;;
      --api-key)
        jira_api_key=$2
        shift 2
        ;;
      --instance)
        jira_instance=$2
        shift 2
        ;;
      -h|--help)
        print_setup_jira_usage
        exit 0
        ;;
      *)
        print_error "Unknown setup-jira argument: $1"
        printf '\n' >&2
        print_setup_jira_usage >&2
        exit 1
        ;;
    esac
  done

  ensure_git_repo "$target_repo"
  target_repo=$(git -C "$target_repo" rev-parse --show-toplevel)

  if [[ -z "$jira_config_file" ]]; then
    jira_config_file=$(resolve_jira_config_path "$target_repo")
  fi

  jira_email=$(prompt_if_empty "$jira_email" "Jira email")
  jira_api_key=$(prompt_if_empty "$jira_api_key" "Jira API key" "true")
  jira_instance=$(prompt_if_empty "$jira_instance" "Jira instance (without .atlassian.net)")

  mkdir -p "$(dirname "$jira_config_file")"

  {
    printf "jira_email=%q\n" "$jira_email"
    printf "jira_api_key=%q\n" "$jira_api_key"
    printf "jira_instance=%q\n" "$jira_instance"
  } > "$jira_config_file"

  chmod 600 "$jira_config_file"
  print_success "Jira credentials saved to $jira_config_file"
}
