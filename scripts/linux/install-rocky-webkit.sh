#!/usr/bin/env bash
set -euo pipefail

# Rocky Linux 10: GTK3 / libsoup3 ABI. Do not substitute GTK4/WebKit 6.0.
source /etc/os-release
if [[ "$ID" != rocky || "${VERSION_ID%%.*}" != 10 ]]; then
  printf 'This script targets Rocky Linux 10 only.\n' >&2
  exit 1
fi
sudo dnf install -y epel-release
sudo dnf --enablerepo=crb install -y webkit2gtk4.1
rpm -q webkit2gtk4.1 javascriptcoregtk4.1 gtk3
