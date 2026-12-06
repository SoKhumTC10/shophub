# ShopHub

Monorepo: `core/` (Laravel + Filament, modular monolith), `services/` (sync, channel, ai), `infra/`, `gateway/`, `contracts/`.

## Khởi động nhanh
```bash
./scripts/bootstrap.sh          # tạo Laravel + Filament + cấu trúc module, bật Postgres/Redis, git init
cd core && php artisan serve    # http://localhost:8000/admin
```

## Quy trình Git
- `main` luôn deploy được, bảo vệ bằng branch protection (bắt buộc PR + CI xanh).
- Nhánh làm việc: `feat/...`, `fix/...`, `chore/...`. Merge bằng Squash.
- Commit theo Conventional Commits: `feat(order): chống tạo đơn trùng`.
- Merge vào `main` -> tự deploy staging. Gắn tag `vX.Y.Z` -> deploy production (cần duyệt).
