#!/usr/bin/env bash
set -euo pipefail

DEV_USER="${DEV_USER:-dev}"
AUTH_KEYS_SRC="${1:-}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "error: run as root" >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y --no-install-recommends \
  ca-certificates \
  curl \
  git \
  locales \
  openssh-server \
  sudo \
  xz-utils

if ! locale -a | grep -qi '^en_US\.utf8$'; then
  sed -i 's/^# *en_US\.UTF-8/en_US.UTF-8/' /etc/locale.gen
  locale-gen
fi

if ! id -u "${DEV_USER}" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G sudo "${DEV_USER}"
else
  usermod -aG sudo "${DEV_USER}"
fi

SUDOERS_TMP="$(mktemp)"
trap 'rm -f "${SUDOERS_TMP}"' EXIT
printf '%s ALL=(ALL) NOPASSWD:ALL\n' "${DEV_USER}" > "${SUDOERS_TMP}"
visudo -cf "${SUDOERS_TMP}" >/dev/null
install -m 0440 "${SUDOERS_TMP}" "/etc/sudoers.d/${DEV_USER}"

cat > /etc/ssh/sshd_config.d/99-dev.conf <<'EOF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
AllowAgentForwarding yes
EOF

SSH_DIR="/home/${DEV_USER}/.ssh"
install -d -m 0700 -o "${DEV_USER}" -g "${DEV_USER}" "${SSH_DIR}"

if [[ -n "${AUTH_KEYS_SRC}" && -s "${AUTH_KEYS_SRC}" ]]; then
  install -m 0600 -o "${DEV_USER}" -g "${DEV_USER}" "${AUTH_KEYS_SRC}" "${SSH_DIR}/authorized_keys"
fi

KNOWN_HOSTS="${SSH_DIR}/known_hosts"
touch "${KNOWN_HOSTS}"
if ! grep -q '^github\.com ' "${KNOWN_HOSTS}"; then
  ssh-keyscan -t ed25519 github.com >> "${KNOWN_HOSTS}" 2>/dev/null
fi
chmod 0644 "${KNOWN_HOSTS}"
chown -R "${DEV_USER}:${DEV_USER}" "${SSH_DIR}"

systemctl enable --now ssh
systemctl reload-or-restart ssh

if [[ ! -x /nix/var/nix/profiles/default/bin/nix ]]; then
  curl -fsSL https://nixos.org/nix/install | sh -s -- --daemon --yes
fi

install -d -m 0755 /etc/nix
touch /etc/nix/nix.conf

ensure_nix_conf() {
  local line="$1"
  if ! grep -qxF "${line}" /etc/nix/nix.conf; then
    printf '%s\n' "${line}" >> /etc/nix/nix.conf
  fi
}

ensure_nix_conf "experimental-features = nix-command flakes"
ensure_nix_conf "trusted-users = root ${DEV_USER}"

systemctl enable --now nix-daemon.socket
systemctl restart nix-daemon.service
