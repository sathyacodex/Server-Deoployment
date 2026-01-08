# Ansible Deployment Behavior — Simplified & Beautified Overview

---

##  Git Operations

* **Checks current branch** – Only inspects, makes no changes.
* **Fetches remote changes** – Downloads updates but doesn’t apply them.
* **Pulls and merges** – Can fail if local uncommitted changes exist.
* **No stash handling** – If local changes exist, the deployment breaks.

---

##  Container Management

* **Restarts ONLY when git changes are detected.**
* **No restarts on .env file changes** – Even if `.env` updates.
* **No restarts on config changes** – Only code changes trigger actions.
* **Smart but limited** – Avoids unnecessary restarts but may skip required ones.

---

##  Environment File Management

* Deploys `.env` files using templates.
* Updates **only if content changes** `diff`.
* Creates **timestamped backups automatically**.
* Applies secure permissions **(600)**.
* Idempotent – Skips when the file already matches the template.

---

##  Deployment Summary Behavior

* Shows accurate status but **only based on git changes**.
* **"Unchanged" means:**

  * No git updates.
  * No restarts.
* **Does NOT track .env updates in summary**.

---

##  Safety Features

* **Dry-run mode** (`--check`) to preview changes.
* **Automatic .env backups**.
* **Service status check** – Shows running containers.
* **Vault support** – Secure handling of secrets.

---

##  Known Limitations

* Git conflicts break deployment — No auto-stash.
* Env file changes **do NOT trigger restarts**.
* All-or-nothing restarts — No per-service selective restart.
* No post-restart health checks.
* Environment updates are not shown in the final summary.

---

##  Quick Fixes Needed

* Add `git stash` before pull.
* Track `.env` changes to trigger restarts.
* Add health checks after deploy.
* Allow partial/specific service deployment.
* Update restart logic to include environment changes.

---

##  Success Indicators

* **"Updated"** – Git changes found + container restarted.
* **"Already up to date"** – No git changes.
* **"Unchanged"** – No restarts performed.
* **Task = changed** – A file or config was modified.
* **Task = ok** – No modification needed.

---

##  Common Failure Points

* Git merge conflicts due to local edits.
* Docker compose build/start failures.
* Network issues (Git/Registry unreachable).
* Permission denied errors.
* Jinja2 template syntax errors.

---

##  File Management Details

* `.env` files have **600 permissions**.
* Backups created with timestamps.
* Changes applied only when needed.
* Backup format:

  ```bash
  .env.<timestamp>~
  ```

---

##  What "Unchanged" REALLY Means

* No git code changes.
* So no container restarts.
* `.env` may have changed OR not — summary does not reflect env changes.
* Services continue with the same running code.

---
