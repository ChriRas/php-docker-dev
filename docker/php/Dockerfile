# syntax=docker/dockerfile:1
#
# Multi-stage PHP-FPM image. Only the path that is needed gets built:
#
#   base ─► db-<DB_DRIVER> ─► fw-<FRAMEWORK> ─► app ─► dev    (without Xdebug)
#                                                  └─► debug  (with Xdebug)
#
# BuildKit skips every stage the target does not need – no PostgreSQL means
# no pdo_pgsql, no TYPO3 means no GraphicsMagick.
# Values come from docker/.env (see compose.yaml, build.args / build.target).

ARG PHP_VERSION=8.6
# mysql | pgsql | sqlite | none
ARG DB_DRIVER=mysql
# php | symfony | laravel | cakephp | typo3 | magento
ARG FRAMEWORK=php

FROM mlocati/php-extension-installer:latest AS installer
FROM composer:2 AS composer

# ---------------------------------------------------------------- Base
FROM php:${PHP_VERSION}-fpm AS base
COPY --from=installer /usr/bin/install-php-extensions /usr/local/bin/
COPY --from=composer /usr/bin/composer /usr/bin/composer
# intl, zip, opcache are needed by practically every project; everything else comes later.
# mbstring is part of the official image up to PHP 8.5, not from 8.6 on – then it gets built.
RUN install-php-extensions intl zip opcache mbstring \
 && apt-get update \
 && apt-get install -y --no-install-recommends git unzip \
 && rm -rf /var/lib/apt/lists/*
ENV PHP_MEMORY_LIMIT=512M

# ---------------------------------------------------------------- Database drivers
FROM base AS db-mysql
RUN install-php-extensions pdo_mysql mysqli

FROM base AS db-pgsql
RUN install-php-extensions pdo_pgsql pgsql

# pdo_sqlite is already in the official image; add the command line tool
FROM base AS db-sqlite
RUN apt-get update \
 && apt-get install -y --no-install-recommends sqlite3 \
 && rm -rf /var/lib/apt/lists/*

FROM base AS db-none

FROM db-${DB_DRIVER} AS db

# ---------------------------------------------------------------- Framework additions
FROM db AS fw-php

FROM db AS fw-symfony
RUN install-php-extensions pcntl

FROM db AS fw-laravel
RUN install-php-extensions pcntl bcmath

FROM db AS fw-cakephp

# TYPO3: image processing via GraphicsMagick, gd as fallback
FROM db AS fw-typo3
RUN install-php-extensions gd exif \
 && apt-get update \
 && apt-get install -y --no-install-recommends graphicsmagick \
 && rm -rf /var/lib/apt/lists/*

# Magento: required extensions according to composer.json, compiling needs a lot of memory
FROM db AS fw-magento
RUN install-php-extensions bcmath gd soap sockets xsl ftp
ENV PHP_MEMORY_LIMIT=2G

FROM fw-${FRAMEWORK} AS app

# Additional extensions from docker/.env (e.g. "redis apcu") – mostly from pecl.php.net.
# If there is no stable release for a brand-new PHP version yet, the beta is tried
# (as of 12/2026: redis 6.3.0 does not build with PHP 8.6, redis 6.4.0RC does).
# If both fail there is only a warning – ./setup reports at the end what is missing.
ARG EXTRA_EXTENSIONS=""
RUN for ext in ${EXTRA_EXTENSIONS}; do \
      install-php-extensions "$ext" \
      || { echo "NOTE: stable $ext not installable – trying $ext-beta"; install-php-extensions "$ext-beta"; } \
      || echo "WARNING: $ext not installed (pecl unreachable or PHP version too new)"; \
    done

COPY php.ini /usr/local/etc/php/conf.d/zz-app.ini

# Match the container user to the host user (otherwise new files belong to root).
# -o allows duplicate IDs (macOS: GID 20 already exists in the container as "dialout").
ARG UID=1000
ARG GID=1000
RUN groupmod -o -g ${GID} www-data \
 && usermod -o -u ${UID} -g ${GID} www-data \
 && mkdir -p /var/www/.composer/cache \
 && chown -R www-data:www-data /var/www

ENV COMPOSER_HOME=/var/www/.composer
WORKDIR /var/www/html

# ---------------------------------------------------------------- Targets
FROM app AS dev
USER www-data

FROM app AS debug
# Stable Xdebug release from pecl; if it does not support the PHP version yet (as of 12/2026:
# Xdebug 3.5 ends at PHP 8.5), the development branch from GitHub is built.
RUN install-php-extensions xdebug \
 || { echo "NOTE: stable Xdebug not installable – building xdebug/xdebug@master"; install-php-extensions xdebug/xdebug@master; } \
 || echo "WARNING: xdebug not installed (pecl/GitHub unreachable or PHP version too new)"
COPY xdebug.ini /usr/local/etc/php/conf.d/zz-xdebug.ini
USER www-data
