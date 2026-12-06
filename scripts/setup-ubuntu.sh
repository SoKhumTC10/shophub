#!/usr/bin/env bash
# Cài môi trường phát triển trên Ubuntu 24.04: PHP 8.3, Composer, Node 22, Docker, Git.
# Chạy bằng user thường (không phải root): ./scripts/setup-ubuntu.sh
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Hãy chạy bằng user thường, script sẽ tự gọi sudo khi cần."; exit 1
fi

echo "==> 1/5 Gói nền và PHP 8.3 (bản mặc định của Ubuntu 24.04)"
sudo apt update
sudo apt install -y git curl unzip zip ca-certificates gnupg lsb-release \
  postgresql-client \
  php-cli php-mbstring php-xml php-curl php-zip php-intl php-bcmath php-gd \
  php-pgsql php-redis php-sqlite3

echo "==> 2/5 Composer"
if ! command -v composer >/dev/null; then
  EXPECTED="$(curl -fsSL https://composer.github.io/installer.sig)"
  php -r "copy('https://getcomposer.org/installer', '/tmp/composer-setup.php');"
  ACTUAL="$(php -r "echo hash_file('sha384', '/tmp/composer-setup.php');")"
  if [ "$EXPECTED" != "$ACTUAL" ]; then
    echo "Chữ ký Composer installer không khớp, dừng lại."; rm -f /tmp/composer-setup.php; exit 1
  fi
  sudo php /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer
  rm -f /tmp/composer-setup.php
fi

echo "==> 3/5 Node.js 22"
if ! command -v node >/dev/null || [ "$(node -v | cut -d. -f1 | tr -d v)" -lt 22 ]; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
  sudo apt install -y nodejs
fi

echo "==> 4/5 Docker Engine + Compose plugin (kho chính thức của Docker)"
if ! command -v docker >/dev/null; then
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo systemctl enable --now docker
fi
if ! id -nG "$USER" | grep -qw docker; then
  sudo usermod -aG docker "$USER"
  NEED_RELOGIN=1
fi

echo "==> 5/5 Kiểm tra phiên bản"
php -v | head -n1
composer --version
node -v
npm -v
git --version
docker --version
docker compose version

echo
if [ "${NEED_RELOGIN:-0}" = "1" ]; then
  echo "QUAN TRỌNG: vừa thêm bạn vào nhóm 'docker'. Hãy ĐĂNG XUẤT rồi đăng nhập lại"
  echo "(hoặc chạy 'newgrp docker') trước khi chạy ./scripts/bootstrap.sh"
fi
echo "Cấu hình git nếu chưa có:"
echo "  git config --global user.name  \"Tên của bạn\""
echo "  git config --global user.email \"email@cua-ban\""
