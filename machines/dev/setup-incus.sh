#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <incus-instance>" >&2
  exit 1
fi

VM="$1"
DEV_USER="${DEV_USER:-dev}"
FLAKE_ATTR="${FLAKE_ATTR:-dev}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

for cmd in incus nix ssh ssh-add tar; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "error: required command not found: ${cmd}" >&2
    exit 1
  fi
done

VM_STATE="$(incus list "^${VM}$" --format csv -c s)"
if [[ "${VM_STATE}" != "RUNNING" ]]; then
  echo "error: instance '${VM}' is not RUNNING (state: ${VM_STATE:-not found})" >&2
  exit 1
fi

if ! ssh-add -l >/dev/null 2>&1; then
  echo "error: ssh-agent has no identities loaded. Run 'ssh-add' first so agent forwarding can fetch private flake inputs." >&2
  exit 1
fi

AUTH_KEYS_TMP="$(mktemp)"
trap 'rm -f "${AUTH_KEYS_TMP}"' EXIT
nix eval --raw --impure --expr \
  "builtins.concatStringsSep \"\\n\" (import ${DOTFILES_DIR}/resources/ssh-keys/koyama.nix)" \
  > "${AUTH_KEYS_TMP}"
printf '\n' >> "${AUTH_KEYS_TMP}"

echo "==> Provisioning root packages, user '${DEV_USER}', SSH, and Nix in ${VM}"
incus file push "${SCRIPT_DIR}/provision.sh" "${VM}/tmp/provision.sh"
incus file push "${AUTH_KEYS_TMP}" "${VM}/tmp/authorized_keys"
incus exec "${VM}" -- env "DEV_USER=${DEV_USER}" bash /tmp/provision.sh /tmp/authorized_keys
incus exec "${VM}" -- rm -f /tmp/provision.sh /tmp/authorized_keys

if incus exec "${VM}" -- test -d "/home/${DEV_USER}/dotfiles/.git"; then
  echo "==> /home/${DEV_USER}/dotfiles already exists; skipping copy"
else
  echo "==> Copying dotfiles to /home/${DEV_USER}/dotfiles"
  tar \
    --exclude=.direnv \
    --exclude=result \
    --exclude=nvim.log \
    -C "${DOTFILES_DIR}" -cf - . \
    | incus exec "${VM}" -- bash -c "mkdir -p /home/${DEV_USER}/dotfiles && tar -xf - -C /home/${DEV_USER}/dotfiles && chown -R ${DEV_USER}:${DEV_USER} /home/${DEV_USER}/dotfiles"
fi

VM_IP="$(incus list "^${VM}$" --format csv -c 4 | awk 'NR==1 {print $1}')"
if [[ -z "${VM_IP}" ]]; then
  echo "error: failed to get IPv4 address for '${VM}'" >&2
  exit 1
fi

echo "==> Applying Home Manager (${FLAKE_ATTR}) via ssh -A ${DEV_USER}@${VM_IP}"
ssh -A -o StrictHostKeyChecking=accept-new "${DEV_USER}@${VM_IP}" \
  bash -s -- "${DEV_USER}" "${FLAKE_ATTR}" <<'EOF'
set -euo pipefail
DEV_USER="$1"
FLAKE_ATTR="$2"

# shellcheck disable=SC1091
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
export PATH="/home/${DEV_USER}/.nix-profile/bin:${PATH}"
export NIX_CONFIG="accept-flake-config = true"

FLAKE_REF="path:/home/${DEV_USER}/dotfiles#${FLAKE_ATTR}"
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch -b backup --flake "${FLAKE_REF}"
else
  nix run github:nix-community/home-manager/release-26.11 -- switch -b backup --flake "${FLAKE_REF}"
fi
EOF

echo "==> Setting fish as default login shell for ${DEV_USER}"
incus exec "${VM}" -- bash -s -- "${DEV_USER}" <<'EOF'
set -euo pipefail
DEV_USER="$1"

FISH_BIN=""
for candidate in \
  "/home/${DEV_USER}/.nix-profile/bin/fish" \
  "/home/${DEV_USER}/.local/state/nix/profiles/home-manager/home-path/bin/fish"; do
  if [[ -x "${candidate}" ]]; then
    FISH_BIN="${candidate}"
    break
  fi
done

if [[ -z "${FISH_BIN}" ]]; then
  echo "error: fish binary not found after home-manager switch" >&2
  exit 1
fi

if ! grep -qxF "${FISH_BIN}" /etc/shells; then
  printf '%s\n' "${FISH_BIN}" >> /etc/shells
fi
chsh -s "${FISH_BIN}" "${DEV_USER}"
EOF

echo "Done. Connect with: ssh -A ${DEV_USER}@${VM_IP}"
