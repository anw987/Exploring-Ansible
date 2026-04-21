#!/bin/bash

set -e

BASE_DIR="ansible"

echo "Creating directory structure..."

mkdir -p $BASE_DIR/{inventories/production/group_vars,inventories/staging/group_vars}

mkdir -p $BASE_DIR/roles/{common,postgresql,java,springboot_app,golang,go_app,nodejs,express_app,nginx,systemd}

# Role subdirectories
for role in common postgresql java springboot_app golang go_app nodejs express_app nginx systemd
do
  mkdir -p $BASE_DIR/roles/$role/{tasks,handlers,vars,templates,files}
done

# Playbooks and shared dirs
mkdir -p $BASE_DIR/{playbooks,files,templates}

echo "Directory structure created successfully."
