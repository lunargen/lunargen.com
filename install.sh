#!/usr/bin/env bash
set -euo pipefail

# Builds LunarGen and installs it as a systemd service on Debian.
# Run as: sudo ./install.sh

if [[ $EUID -ne 0 ]]; then
  echo "Please run as root (sudo ./install.sh)" >&2
  exit 1
fi

cd "$(dirname "${BASH_SOURCE[0]}")"

echo "Building lunargen..."
CGO_ENABLED=0 go build -o lunargen .

echo "Installing binary to /usr/local/bin/lunargen..."
install -m 0755 lunargen /usr/local/bin/lunargen

echo "Installing systemd unit..."
install -m 0644 lunargen.service /etc/systemd/system/lunargen.service

echo "Reloading systemd and starting the service..."
systemctl daemon-reload
systemctl enable --now lunargen

echo "Done. LunarGen is running at http://localhost:9393"
systemctl status lunargen --no-pager
