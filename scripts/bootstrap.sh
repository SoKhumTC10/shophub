#!/usr/bin/env bash
# Khởi tạo toàn bộ dự án. Chạy từ thư mục gốc repo: ./scripts/bootstrap.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

for bin in php composer git; do
  command -v "$bin" >/dev/null || { echo "Thiếu '$bin'. Hãy cài trước rồi chạy lại."; exit 1; }
done

set_env() { # set_env <file> <KEY> <value>
  local f="$1" k="$2" v="$3"
  if grep -qE "^#?[[:space:]]*${k}=" "$f"; then
    sed -i.bak -E "s|^#?[[:space:]]*${k}=.*|${k}=${v}|" "$f" && rm -f "$f.bak"
  else
    echo "${k}=${v}" >> "$f"
  fi
}

echo "==> 1/5 Tạo cấu trúc thư mục"
for d in services/sync services/channel services/ai gateway contracts docs; do
  mkdir -p "$d"
  touch "$d/.gitkeep"
done

echo "==> 2/5 Tạo Laravel (core)"
if [ ! -f core/artisan ]; then
  KEEP="$(mktemp -d)"
  cp core/Dockerfile core/.dockerignore "$KEEP/"
  rm -rf core
  composer create-project laravel/laravel core --prefer-dist --no-interaction
  cp "$KEEP/Dockerfile" "$KEEP/.dockerignore" core/
fi

cd core

echo "==> 3/5 Cài Filament và thư viện nền"
composer require filament/filament laravel/horizon spatie/laravel-permission spatie/laravel-activitylog --no-interaction
composer require --dev pestphp/pest pestphp/pest-plugin-laravel larastan/larastan --no-interaction --with-all-dependencies
php artisan filament:install --panels --no-interaction || echo "(!) Chạy tay: php artisan filament:install --panels"
php artisan horizon:install || true
vendor/bin/pest --init || true

cat > phpstan.neon <<'NEON'
includes:
    - vendor/larastan/larastan/extension.neon

parameters:
    level: 5
    paths:
        - app
NEON

echo "==> 4/5 Tạo khung module và cấu hình .env"
for m in Tenant Catalog Inventory Order Finance Affiliate; do
  for s in Models Actions Events Listeners Policies Filament DTOs; do
    mkdir -p "app/Modules/$m/$s"
    touch "app/Modules/$m/$s/.gitkeep"
  done
done

for f in .env.example .env; do
  [ -f "$f" ] || continue
  set_env "$f" DB_CONNECTION pgsql
  set_env "$f" DB_HOST 127.0.0.1
  set_env "$f" DB_PORT 5432
  set_env "$f" DB_DATABASE shophub
  set_env "$f" DB_USERNAME shophub
  set_env "$f" DB_PASSWORD secret
  set_env "$f" REDIS_HOST 127.0.0.1
  set_env "$f" CACHE_STORE redis
  set_env "$f" SESSION_DRIVER redis
  set_env "$f" QUEUE_CONNECTION redis
  set_env "$f" APP_LOCALE vi
  set_env "$f" MAIL_HOST 127.0.0.1
  set_env "$f" MAIL_PORT 1025
done

cd "$ROOT"

echo "==> 5/5 Bật Postgres/Redis và khởi tạo git"
if command -v docker >/dev/null; then
  docker compose -f infra/docker-compose.dev.yml up -d --wait
  (cd core && php artisan migrate --no-interaction) || echo "(!) Migrate lỗi, kiểm tra kết nối DB."
else
  echo "(!) Chưa có Docker: tự cài PostgreSQL 16 + pgvector + Redis rồi chạy 'php artisan migrate'."
fi

if [ ! -d .git ]; then
  git init -b main
  git add -A
  git commit -m "chore: bootstrap monorepo (Laravel + Filament, CI/CD, infra)"
fi

echo
echo "Xong. Tạo tài khoản admin: cd core && php artisan make:filament-user"
echo "Chạy thử: php artisan serve  ->  http://localhost:8000/admin"
