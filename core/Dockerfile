# syntax=docker/dockerfile:1

FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --optimize --no-dev --classmap-authoritative

FROM node:25-alpine AS assets
WORKDIR /app
COPY --from=vendor /app /app
RUN npm ci && npm run build

FROM serversideup/php:8.3-fpm-nginx AS app
USER root
RUN install-php-extensions intl bcmath pdo_pgsql redis
USER www-data
ENV PHP_OPCACHE_ENABLE=1
WORKDIR /var/www/html
COPY --chown=www-data:www-data --from=vendor /app /var/www/html
COPY --chown=www-data:www-data --from=assets /app/public/build /var/www/html/public/build
