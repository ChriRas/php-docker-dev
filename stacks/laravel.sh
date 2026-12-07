# Laravel: official skeleton (laravel/laravel)
STACK_TITLE="Laravel"
STACK_DOCROOT=public
STACK_DBS="mariadb mysql postgres sqlite none"
STACK_PHPS="8.6 8.5 8.4"
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcut in ./dc
STACK_DC=artisan

# Laravel reads DB_*, MAIL_*, REDIS_* – real environment variables take precedence over .env
stack_env() {
    case "$DB_ENGINE" in
        mariadb)  echo "DB_CONNECTION=mariadb" ;;
        mysql)    echo "DB_CONNECTION=mysql" ;;
        postgres) echo "DB_CONNECTION=pgsql" ;;
        sqlite)   echo "DB_CONNECTION=sqlite" ;;
        # no database: sessions and cache in files, jobs run immediately
        none)     echo "SESSION_DRIVER=file"; echo "CACHE_STORE=file"; echo "QUEUE_CONNECTION=sync" ;;
    esac
    if has_service mailpit; then
        echo "MAIL_MAILER=smtp"
        echo "MAIL_HOST=mailpit"
        echo "MAIL_PORT=1025"
    fi
    if has_service redis; then
        echo "REDIS_HOST=redis"
    fi
}

stack_install() {
    # Laravel's post-create-project-cmd: key:generate and migrate (against the chosen DB)
    create_project laravel/laravel
    if [ "$DB_ENGINE" = none ]; then
        # Laravel's install script always creates and migrates database/database.sqlite – not wanted here
        ./dc exec php rm -f database/database.sqlite
    fi
    if has_service redis; then
        # phpredis cannot be built for every PHP version (e.g. 8.6) – fall back to predis (plain PHP)
        if ./dc php -r 'exit(extension_loaded("redis") ? 0 : 1);'; then
            echo "REDIS_CLIENT=phpredis" >> docker/php.env
        else
            echo "Note: PHP extension redis is missing – using predis/predis."
            ./dc composer require --no-interaction predis/predis
            echo "REDIS_CLIENT=predis" >> docker/php.env
        fi
        ./dc up -d php
    fi
    ./dc artisan about --only=environment,drivers
}

stack_next() {
    if [ "$DB_ENGINE" = none ]; then
        echo "No database: sessions and cache use files, queues run synchronously (docker/php.env)."
        echo "Examples:   ./dc artisan make:controller HelloController"
    else
        echo "Examples:   ./dc artisan make:model Product -mcr"
        echo "            ./dc artisan migrate"
    fi
    echo "            ./dc artisan test"
    echo "The frontend (Vite/npm) does not run in the PHP container – if needed, on your machine: npm install && npm run dev"
}
