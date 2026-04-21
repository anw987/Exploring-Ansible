#!/bin/bash

set -e

BASE_DIR="ansible"

echo "Populating default configurations..."

########################################
# ansible.cfg
########################################
cat <<EOF > $BASE_DIR/ansible.cfg
[defaults]
inventory = ./inventories/production/hosts.ini
roles_path = ./roles
stdout_callback = yaml
retry_files_enabled = False

host_key_checking = False
timeout = 30
interpreter_python = auto_silent

[privilege_escalation]
become = True
become_method = sudo
become_user = root
become_ask_pass = False
EOF

########################################
# INVENTORY
########################################
cat <<EOF > $BASE_DIR/inventories/production/hosts.ini
[all:vars]
ansible_user=azureuser
ansible_ssh_private_key_file=~/ansible/peserta-key.pem
ansible_python_interpreter=/usr/bin/python3

[db]
db1 ansible_host=10.0.120.14

[app]
app1 ansible_host=10.0.120.14

[web]
web1 ansible_host=10.0.120.14
EOF

cat <<EOF > $BASE_DIR/inventories/staging/hosts.ini
[all:vars]
ansible_connection=local

[all]
localhost
EOF
########################################
# GROUP VARS
########################################
cat <<EOF > $BASE_DIR/inventories/production/group_vars/all.yml
env: production
timezone: Asia/Jakarta
EOF

cat <<EOF > $BASE_DIR/inventories/production/group_vars/db.yml
postgres_version: 16
postgres_user: appuser
postgres_password: apppass
postgres_db: appdb
EOF

cat <<EOF > $BASE_DIR/inventories/production/group_vars/app.yml
app_base_dir: /opt/apps
EOF

cat <<EOF > $BASE_DIR/inventories/production/group_vars/web.yml
nginx_worker_processes: auto
EOF

########################################
# PLAYBOOKS
########################################
cat <<EOF > $BASE_DIR/playbooks/site.yml
- import_playbook: db.yml
- import_playbook: app.yml
- import_playbook: web.yml
EOF

cat <<EOF > $BASE_DIR/playbooks/common.yml
- hosts: all
  roles:
    - role: common
      tags: common
EOF

cat <<EOF > $BASE_DIR/playbooks/db.yml
- hosts: db
  roles:
    - postgresql
EOF

cat <<EOF > $BASE_DIR/playbooks/app.yml
- hosts: app
  roles:
    - java
    - springboot_app
    - golang
    - go_app
    - nodejs
    - express_app
EOF

cat <<EOF > $BASE_DIR/playbooks/web.yml
- hosts: web
  roles:
    - nginx
EOF

########################################
# COMMON ROLE
########################################
########################################
# COMMON ROLE (RHEL 9.4 READY)
########################################
cat <<EOF > $BASE_DIR/roles/common/tasks/main.yml
- name: Install EPEL repository (RHEL 9)
  dnf:
    name: https://dl.fedoraproject.org/pub/epel/epel-release-latest-9.noarch.rpm
    state: present
    disable_gpg_check: yes
  when: ansible_os_family == "RedHat"

- name: Install basic packages on RHEL
  dnf:
    name:
      - curl
      - wget
      - vim
      - htop
    state: present
    update_cache: yes
  when: ansible_os_family == "RedHat"

- name: Install basic packages on Debian/Ubuntu
  apt:
    name:
      - curl
      - wget
      - vim
      - htop
    state: present
    update_cache: yes
  when: ansible_os_family == "Debian"
EOF

########################################
# POSTGRESQL ROLE
########################################
cat <<'EOF' > $BASE_DIR/roles/postgresql/tasks/main.yml

########################################
# INSTALL POSTGRESQL (DEFAULT RHEL)
########################################
- name: Install PostgreSQL server
  dnf:
    name:
      - postgresql-server
      - postgresql
    state: present
    update_cache: yes

########################################
# INIT DB
########################################
- name: Initialize database
  command: postgresql-setup --initdb
  args:
    creates: /var/lib/pgsql/data/PG_VERSION

########################################
# ENABLE + START
########################################
- name: Enable and start PostgreSQL
  service:
    name: postgresql
    state: started
    enabled: yes

########################################
# CONFIGURE REMOTE ACCESS
########################################
- name: Allow listen on all interfaces
  lineinfile:
    path: /var/lib/pgsql/data/postgresql.conf
    regexp: '^#?listen_addresses'
    line: "listen_addresses = '*'"

- name: Allow all IP access (TESTING ONLY)
  lineinfile:
    path: /var/lib/pgsql/data/pg_hba.conf
    line: "host    all             all             0.0.0.0/0               md5"

########################################
# CREATE USER
########################################
- name: Create pgtest user
  become_user: postgres
  shell: |
    psql -tc "SELECT 1 FROM pg_roles WHERE rolname='pgtest'" | grep -q 1 || \
    psql -c "CREATE USER pgtest WITH PASSWORD 'test123';"

- name: Grant privileges
  become_user: postgres
  shell: |
    psql -c "ALTER USER pgtest WITH SUPERUSER;"

########################################
# FIREWALL
########################################
- name: Open PostgreSQL port
  firewalld:
    port: 5432/tcp
    permanent: yes
    state: enabled
    immediate: yes

########################################
# RESTART
########################################
- name: Restart PostgreSQL
  service:
    name: postgresql
    state: restarted

EOF

########################################
# JAVA ROLE
########################################
cat <<'EOF' > $BASE_DIR/roles/java/tasks/main.yml
- name: Enable CRB repository (required for some packages)
  command: dnf config-manager --set-enabled crb
  ignore_errors: yes
  when: ansible_os_family == "RedHat"

- name: Install OpenJDK 21 (RHEL 9)
  dnf:
    name: java-21-openjdk-devel
    state: present
    update_cache: yes
  when: ansible_os_family == "RedHat"

- name: Verify Java installation
  command: java -version
  register: java_version
  changed_when: false

- debug:
    var: java_version.stdout_lines
EOF
########################################
# SPRINGBOOT APP ROLE
########################################
cat <<EOF > $BASE_DIR/roles/springboot_app/tasks/main.yml
- name: Create app directory
  file:
    path: "{{ app_base_dir }}/springboot"
    state: directory

- name: Copy jar (placeholder)
  copy:
    src: app.jar
    dest: "{{ app_base_dir }}/springboot/app.jar"
EOF

########################################
# GOLANG ROLE
########################################
cat <<EOF > $BASE_DIR/roles/golang/tasks/main.yml
- name: Install Go
  dnf:
    name: golang
    state: present
    update_cache: yes
EOF

########################################
# GO APP ROLE
########################################
cat <<EOF > $BASE_DIR/roles/go_app/tasks/main.yml
- name: Create Go app dir
  file:
    path: "{{ app_base_dir }}/go"
    state: directory
EOF

########################################
# NODEJS ROLE
########################################
cat <<EOF > $BASE_DIR/roles/nodejs/tasks/main.yml
- name: Install Node.js and npm
  dnf:
    name:
      - nodejs
      - npm
    state: present
    update_cache: yes
EOF

########################################
# EXPRESS APP ROLE
########################################
cat <<'EOF' > $BASE_DIR/roles/express_app/tasks/main.yml

########################################
# CREATE SERVICE USER
########################################
- name: Create nodeapp user
  user:
    name: nodeapp
    system: yes
    shell: /sbin/nologin

########################################
# CREATE APP DIRECTORY
########################################
- name: Create Node app directory
  file:
    path: "{{ app_base_dir }}/node"
    state: directory
    owner: nodeapp
    group: nodeapp
    mode: '0755'

########################################
# CREATE SIMPLE EXPRESS APP
########################################
- name: Create app.js (styled UI)
  copy:
    dest: "{{ app_base_dir }}/node/app.js"
    content: |
      const express = require('express');
      const app = express();
      const port = 14045;

      app.get('/', (req, res) => {
        res.send(`
          <!DOCTYPE html>
          <html lang="en">
          <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Hello NodeJS</title>
            <style>
              body {
                margin: 0;
                height: 100vh;
                display: flex;
                justify-content: center;
                align-items: center;
                background: linear-gradient(135deg, #1e3c72, #2a5298);
                font-family: Arial, sans-serif;
                color: white;
              }

              .container {
                text-align: center;
              }

              h1 {
                font-size: 3em;
                margin: 0;
              }

              p {
                margin-top: 10px;
                font-size: 1.2em;
                opacity: 0.8;
              }
            </style>
          </head>
          <body>
            <div class="container">
              <h1>Hello NodeJS!! 🚀</h1>
              <p>Running on port 14045</p>
            </div>
          </body>
          </html>
        `);
      });

      app.listen(port, '0.0.0.0', () => {
        console.log(`App running on port ${port}`);
      });
    owner: nodeapp
    group: nodeapp
    mode: '0755'
########################################
# INIT NODE PROJECT
########################################
- name: Initialize npm project
  shell: |
    cd {{ app_base_dir }}/node
    npm init -y
  args:
    creates: "{{ app_base_dir }}/node/package.json"

- name: Install express
  shell: |
    cd {{ app_base_dir }}/node
    npm install express
  args:
    creates: "{{ app_base_dir }}/node/node_modules"

########################################
# FIX PERMISSIONS (IMPORTANT)
########################################
- name: Ensure ownership
  file:
    path: "{{ app_base_dir }}/node"
    owner: nodeapp
    group: nodeapp
    recurse: yes

########################################
# CREATE SYSTEMD SERVICE
########################################
- name: Create systemd service
  copy:
    dest: /etc/systemd/system/nodeapp.service
    content: |
      [Unit]
      Description=Node.js Express App
      After=network.target

      [Service]
      Type=simple
      User=nodeapp
      Group=nodeapp
      WorkingDirectory={{ app_base_dir }}/node
      ExecStart=/usr/bin/node app.js
      Restart=always
      RestartSec=5
      Environment=NODE_ENV=production

      NoNewPrivileges=true
      PrivateTmp=true

      [Install]
      WantedBy=multi-user.target

########################################
# START SERVICE
########################################
- name: restart nodeapp
  service:
    name: nodeapp
    state: restarted

- name: Reload systemd
  command: systemctl daemon-reload

- name: Enable and start nodeapp
  service:
    name: nodeapp
    state: started
    enabled: yes

########################################
# OPEN FIREWALL
########################################
- name: Open port 14045
  firewalld:
    port: 14045/tcp
    permanent: yes
    state: enabled
    immediate: yes

EOF

########################################
# NGINX ROLE
########################################
cat <<'EOF' > $BASE_DIR/roles/nginx/tasks/main.yml
- name: Install Nginx
  dnf:
    name: nginx
    state: present
    update_cache: yes

- name: Ensure Nginx is enabled and started
  service:
    name: nginx
    state: started
    enabled: yes

- name: Create default index.html
  copy:
    dest: /usr/share/nginx/html/index.html
    content: |
      <!DOCTYPE html>
      <html>
      <head>
          <title>Hello World</title>
      </head>
      <body>
          <h1>Hello World from Ansible 🚀</h1>
          <p>Nginx is working!</p>
      </body>
      </html>
    owner: root
    group: root
    mode: '0644'

- name: Ensure correct permissions on web root
  file:
    path: /usr/share/nginx/html
    state: directory
    mode: '0755'

- name: Restart Nginx
  service:
    name: nginx
    state: restarted

- name: Open HTTP port in firewall
  firewalld:
    service: http
    permanent: yes
    state: enabled
    immediate: yes
EOF

