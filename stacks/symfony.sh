# Symfony: skeleton + Doctrine ORM + Maker + test pack + PHPStan
STACK_TITLE="Symfony (skeleton, Doctrine, Maker, test pack)"
STACK_DOCROOT=public
STACK_DBS="mariadb mysql postgres sqlite none"
STACK_PHPS="8.6 8.5 8.4"
# version menu: newest LTS first (Symfony LTS = x.4), then the newest major
STACK_VERSIONS=("7.4|Symfony 7.4 LTS (newest LTS)" "8|Symfony 8 (newest, currently 8.2)")
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcut in ./dc
STACK_DC=console

stack_env() { :; }

stack_install() {
    create_project "symfony/skeleton:${FW_VERSION:-7.4}.*"
    # No Docker recipes from Symfony Flex – the environment comes from here
    ./dc composer config --json extra.symfony.docker false
    if [ "$DB_ENGINE" != none ]; then
        ./dc composer require --no-interaction symfony/orm-pack
    fi
    ./dc composer require --dev --no-interaction symfony/maker-bundle symfony/test-pack phpstan/phpstan
    ./dc console about
}

stack_next() {
    echo "DATABASE_URL comes from docker/php.env and overrides .env."
    echo "Examples:   ./dc console make:controller Hello"
    echo "            ./dc console make:entity Product"
    echo "            ./dc console doctrine:migrations:diff && ./dc console doctrine:migrations:migrate -n"
    echo "            ./dc test"
}
