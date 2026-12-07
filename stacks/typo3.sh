# TYPO3 14 LTS: base distribution + unattended "typo3 setup"
STACK_TITLE="TYPO3 14 LTS"
STACK_DOCROOT=public
# no "none": TYPO3 cannot run without a database
STACK_DBS="mariadb mysql postgres sqlite"
STACK_PHPS="8.6 8.5 8.4"
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcut in ./dc
STACK_DC=typo3

stack_env() {
    echo "TYPO3_CONTEXT=Development"
}

stack_install() {
    create_project "typo3/cms-base-distribution:^14"

    case "$DB_ENGINE" in
        mariadb|mysql) db_args="--driver=mysqli --host=db --port=3306 --dbname=app --username=app --password=app" ;;
        postgres)      db_args="--driver=postgres --host=db --port=5432 --dbname=app --username=app --password=app" ;;
        sqlite)        db_args="--driver=sqlite" ;;
    esac
    # shellcheck disable=SC2086
    ./dc typo3 setup \
        --no-interaction --force --server-type=other \
        $db_args \
        --admin-username=admin --admin-user-password="$ADMIN_PASSWORD" --admin-email=admin@example.com \
        --project-name="$PROJECT_NAME" \
        --create-site="http://localhost:$WEB_PORT/"

    # Locally the host arrives as localhost:<port>, nginx reports SERVER_NAME "_" – allow any host
    if [ ! -f config/system/additional.php ]; then
        cat > config/system/additional.php <<'PHP'
<?php
// Local Docker environment only: allow the host header localhost:<port>
$GLOBALS['TYPO3_CONF_VARS']['SYS']['trustedHostsPattern'] = '.*';
PHP
    fi
    ./dc typo3 cache:flush
}

stack_next() {
    echo "Backend:    http://localhost:$WEB_PORT/typo3   user admin / $ADMIN_PASSWORD"
    echo "Examples:   ./dc typo3 cache:flush"
    echo "            ./dc typo3 extension:list"
    echo "            ./dc composer require georgringer/news"
}
