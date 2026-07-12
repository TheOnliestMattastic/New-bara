#!/usr/bin/env bash
set -euo pipefail

# --- Constants ---
readonly SCRIPT_NAME="${0##*/}"
readonly LOG_PREFIX="[${SCRIPT_NAME}]"

# --- Log Wrappers ---
log_info() { echo -e "${LOG_PREFIX} [I AM INFORM] $*"; }
log_err() { echo -e "${LOG_PREFIX} [I AM ERROR] $*" >&2; }
log_ok() { echo -e "${LOG_PREFIX} [I AM OKAY] $*"; }

# --- Validation and Hardening ---
early_exit() {
  local exit_code=$?
  if [[ "${exit_code}" -ne 0 ]]; then
    log_err "Script terminated abnormally with exit code ${exit_code}."
  fi
  exit "${exit_code}"
}
trap early_exit EXIT INT TERM

check_privileges() {
  if [[ "${EUID}" -ne 0 ]]; then
    log_err "Root privileges required. Run via sudo."
    exit 1
  fi
}

check_args() {
  if [[ $# -lt 1 ]]; then
    log_err "Usage: ./${SCRIPT_NAME} <path_to_package_file> [path_to_repo_file]"
    exit 1
  fi

  if [[ ! -f "$1" ]]; then
    log_err "Package list not found: $1"
    exit 1
  fi
}

# --- Add Repos ---
add_repos() {
  local repo_file="${1:-}"
  if [[ -z "${repo_file}" || ! -f "${repo_file}" ]]; then
    return 0
  fi

  local repos=()
  log_info "Reading repo list: ${repo_file}"

  # clean data
  mapfile -t repos < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "${repo_file}" | grep -v '^$')

  for repo in "${repos[@]}"; do
    log_info "Enabling Copr repository: ${repo}"
    if ! dnf copr enable -y "${repo}"; then
      log_err "Failed to enable Copr repository: ${repo}"
      exit 1
    fi
  done
}

# --- Post Process ---
cleanup() {
  log_info "Initiating post-installation cleanup..."
  if dnf clean all && dnf autoremove -y; then
    log_ok "Cleanup process completed."
  else
    log_err "Encountered an issue while cleaning."
    exit 1
  fi
}

# --- Core ---
main() {
  check_privileges
  check_args "$@"

  local pkg_file="$1"
  local repo_file="${2:-}"
  local packages=()

  add_repos "${repo_file}"
  log_info "Reading list: ${pkg_file}"

  # clean data
  mapfile -t packages < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "${pkg_file}" | grep -v '^$')

  # abort if no valid packages found
  if [[ ${#packages[@]} -eq 0 ]]; then
    log_info "No valid packages found in ${pkg_file}. Nothing to do."
    exit 0
  fi

  log_info "Found ${#packages[@]} packages to install. Handing off to dnf..."

  # install packages
  if dnf install -y "${packages[@]}"; then
    log_ok "Installation complete."
    cleanup
  else
    log_err "DNF encountered a fatal error."
    exit 1
  fi
}

main "$@"
