# Ansible Exploration

This repo is a simple playground to understand how Ansible works in a more practical way.
It’s not meant to be perfect or production-ready — just a hands-on setup to explore structure, roles, and basic provisioning.

---

## 🧱 Project Structure

There are 4 helper scripts to bootstrap everything:

### 1. `create_dir.sh`

Creates the basic Ansible directory structure (roles, playbooks, inventory, etc).

---

### 2. `create_file.sh`

Generates the initial files inside those directories (main.yml, inventory file, etc).

---

### 3. `default_config.sh`

Fills those files with default configurations:

* roles
* tasks
* basic setup for each component

---

### 4. `reload.sh`

Convenience script to reset everything.

Basically runs:

```bash
create_dir.sh → create_file.sh → default_config.sh
```

Useful when you want a clean start.

---

## 🖥️ Hosts Setup

The setup simulates 3 types of servers:

* **db** → database server
* **app** → application server
* **web** → web server (nginx)

---

## ⚙️ What Each Role Does

### 🔧 Common

Installed on all hosts:

* vim
* wget
* htop

---

### 🗄️ DB (PostgreSQL)

* Install PostgreSQL (default from OS repo)
* Initialize database
* Create user
* Allow external access
* Open firewall (5432)

---

### 🧪 App Server

Installs runtimes:

* Java
* Go
* Node.js

Then deploys simple apps:

* Java / Go → placeholder apps
* Node.js (Express):

  * simple HTTP server (`Hello NodeJS`)
  * runs on port **14045**
  * configured as **systemd service**
  * auto-restart enabled
  * service reload triggered on playbook run

Also:

* opens firewall for app port

---

### 🌐 Web (Nginx)

* Install Nginx
* Create default page (hello world)
* Enable and start service
* Open firewall (port 80)

---

## ▶️ Sample Commands

### 🔹 Test connection to all hosts

```bash
ansible all -m ping
```

Checks if Ansible can connect to all defined hosts via SSH.

---

### 🔹 Run common setup

```bash
ansible-playbook playbooks/common.yml -vv
```

Installs basic tools (vim, wget, htop) on all hosts.
`-vv` gives more verbose output for debugging.

---

### 🔹 Setup application server

```bash
ansible-playbook playbooks/app.yml
```

Installs runtimes (Java, Go, Node.js) and deploys sample apps.
Also configures the Node.js app as a systemd service.

---

### 🔹 Setup web server

```bash
ansible-playbook playbooks/web.yml
```

Installs and configures Nginx.

---

### 🔹 Setup database server

```bash
ansible-playbook playbooks/db.yml
```

Installs PostgreSQL, initializes DB, creates user, and opens firewall access.

---

## 🧠 Notes

* This project focuses on **learning structure and flow**, not optimization.
* Some configs (like open firewall or simple passwords) are intentionally basic.
* Services are configured to be easy to test, not hardened.

---

## 🎯 Goal

The main goal of this repo is to:

* understand Ansible directory structure
* practice writing roles and playbooks
* see how different components (db/app/web) are provisioned
* experiment safely before building something more serious

---

Feel free to modify, break, and rebuild — that’s the whole point of this project.
