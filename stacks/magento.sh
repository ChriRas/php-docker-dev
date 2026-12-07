# Magento Open Source 2.4 – packages from the Mage-OS mirror (no Marketplace keys)
# or from repo.magento.com (with keys). Needs OpenSearch and a lot of memory.
STACK_TITLE="Magento Open Source 2.4 (with OpenSearch)"
STACK_DOCROOT=pub
# Magento only supports MariaDB/MySQL – no SQLite, no PostgreSQL, no "none"
STACK_DBS="mariadb mysql"
STACK_PHPS="8.5 8.4"
STACK_SERVICES="opensearch"
STACK_NGINX=magento
# framework shortcut in ./dc
STACK_DC=magento

stack_env() { :; }

stack_install() {
    if [ "${MAGENTO_REPO:-mirror}" = adobe ]; then
        ./dc composer config -g http-basic.repo.magento.com "$MAGENTO_PUBLIC_KEY" "$MAGENTO_PRIVATE_KEY"
        repo_url="https://repo.magento.com/"
    else
        repo_url="https://mirror.mage-os.org/"
    fi
    create_project magento/project-community-edition --repository-url="$repo_url"

    ./dc magento setup:install \
        --base-url="http://localhost:$WEB_PORT/" \
        --db-host=db --db-name=app --db-user=app --db-password=app \
        --admin-firstname=Admin --admin-lastname=Admin \
        --admin-email=admin@example.com --admin-user=admin --admin-password="$ADMIN_PASSWORD" \
        --backend-frontname=admin \
        --language=en_US --currency=EUR --timezone=Europe/Berlin \
        --use-rewrites=1 \
        --search-engine=opensearch --opensearch-host=opensearch --opensearch-port=9200 \
        --cleanup-database
    # Two-factor login in the admin panel only gets in the way locally
    ./dc magento module:disable Magento_AdminAdobeImsTwoFactorAuth Magento_TwoFactorAuth
    ./dc magento deploy:mode:set developer
    ./dc magento cache:flush
    # nginx only reads nginx.conf.sample now
    ./dc restart web
}

stack_next() {
    echo "Admin:      http://localhost:$WEB_PORT/admin   user admin / $ADMIN_PASSWORD"
    echo "Examples:   ./dc magento cache:flush"
    echo "            ./dc magento setup:upgrade"
    echo "            ./dc magento indexer:reindex"
}
