# Environment only – for an existing project (or an empty directory)
STACK_TITLE="Environment only – add to an existing project"
STACK_DOCROOT=public
STACK_DBS="mariadb mysql postgres sqlite none"
STACK_PHPS="8.6 8.5 8.4"
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcuts in ./dc: detected from the project files (see setup)
STACK_DC=detect
STACK_ASK_DOCROOT=1

stack_env() { :; }

stack_install() {
    if [ -f composer.json ] && [ ! -d vendor ]; then
        ./dc composer install --no-interaction
    fi
}

stack_next() {
    echo "Docroot: $DOCROOT – change it in docker/.env (DOCROOT=…), then ./dc start"
}
