#!/bin/bash

set -e

BASE_DIR="ansible"

echo "Creating files..."

# Inventory files
touch $BASE_DIR/inventories/production/hosts.ini
touch $BASE_DIR/inventories/staging/hosts.ini

# Group vars
touch $BASE_DIR/inventories/production/group_vars/{all.yml,db.yml,app.yml,web.yml}
touch $BASE_DIR/inventories/staging/group_vars/all.yml

# Role main files
for role in common postgresql java springboot_app golang go_app nodejs express_app nginx systemd
do
  touch $BASE_DIR/roles/$role/tasks/main.yml
  touch $BASE_DIR/roles/$role/handlers/main.yml
  touch $BASE_DIR/roles/$role/vars/main.yml
done

# Playbooks
touch $BASE_DIR/playbooks/{site.yml,db.yml,app.yml,web.yml}

# Root files
touch $BASE_DIR/ansible.cfg

echo "Files created successfully."
