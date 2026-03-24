#!/usr/bin/env bash

if [[ -t 1 ]]; then
  COLOR_RESET=$'\033[0m'
  COLOR_BOLD=$'\033[1m'
  COLOR_DIM=$'\033[2m'
  COLOR_RED=$'\033[31m'
  COLOR_GREEN=$'\033[32m'
  COLOR_YELLOW=$'\033[33m'
  COLOR_BLUE=$'\033[34m'
  COLOR_CYAN=$'\033[36m'
else
  COLOR_RESET=""
  COLOR_BOLD=""
  COLOR_DIM=""
  COLOR_RED=""
  COLOR_GREEN=""
  COLOR_YELLOW=""
  COLOR_BLUE=""
  COLOR_CYAN=""
fi

SPINNER_FRAMES=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")

clear_hook_line() {
  if [[ -t 1 ]]; then
    printf "\r\033[2K"
  fi
}

print_divider() {
  printf "%b\n" "${COLOR_DIM}────────────────────────────────────────────────────────${COLOR_RESET}"
}

print_title() {
  print_divider
  printf "%b\n" "${COLOR_BOLD}${COLOR_BLUE}$1${COLOR_RESET}"
  print_divider
}

print_info() {
  printf "%b\n" "${COLOR_CYAN}•${COLOR_RESET} $1"
}

print_success() {
  printf "%b\n" "${COLOR_GREEN}✔${COLOR_RESET} $1"
}

print_warning() {
  printf "%b\n" "${COLOR_YELLOW}▲${COLOR_RESET} $1"
}

print_error() {
  printf "%b\n" "${COLOR_RED}✖${COLOR_RESET} $1"
}

print_log_block() {
  local title=$1
  local log_file=$2

  print_error "$title"
  if [[ -s "$log_file" ]]; then
    printf "%b\n" "${COLOR_DIM}----- command output -----${COLOR_RESET}"
    sed 's/^/  /' "$log_file"
    printf "%b\n" "${COLOR_DIM}--------------------------${COLOR_RESET}"
  fi
}

run_with_spinner() {
  local label=$1
  local log_file=$2
  shift 2

  : > "$log_file"

  local start_seconds=$SECONDS
  local status=0
  local frame_index=0

  if [[ -t 1 ]]; then
    "$@" >"$log_file" 2>&1 &
    local pid=$!

    while kill -0 "$pid" 2>/dev/null; do
      clear_hook_line
      printf "%b %s" "${COLOR_BLUE}${SPINNER_FRAMES[$((frame_index % ${#SPINNER_FRAMES[@]}))]}${COLOR_RESET}" "$label"
      frame_index=$((frame_index + 1))
      sleep 0.1
    done

    wait "$pid"
    status=$?
    clear_hook_line
  else
    printf "%s\n" "$label"
    "$@" >"$log_file" 2>&1
    status=$?
  fi

  local duration=$((SECONDS - start_seconds))
  if [[ $status -eq 0 ]]; then
    print_success "$label (${duration}s)"
  else
    print_error "$label (${duration}s)"
  fi

  return "$status"
}
