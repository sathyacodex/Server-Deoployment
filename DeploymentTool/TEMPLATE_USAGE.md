# How to Setup New Client Using Templates

## Step 1: Copy Inventory Template
```bash
cp inventory/template.ini inventory/newclient_dev.ini
```

Edit `inventory/newclient_dev.ini` and replace all `[PLACEHOLDERS]`.

## Step 2: Copy Secrets Template
```bash
cp vars/secrets_template.yml vars/newclient_dev_secrets.yml
```

Edit and fill in actual secrets, then encrypt:
```bash
ansible-vault encrypt vars/newclient_dev_secrets.yml
echo "your_vault_password" > .vault_password_newclient_dev
chmod 600 .vault_password_newclient_dev
```

## Step 3: Copy Environment Templates
```bash
cp templates/backend_template.env.j2 templates/backend_newclient.env.j2
cp templates/frontend_template.env.j2 templates/frontend_newclient.env.j2
cp templates/mqtt_template.env.j2 templates/mqtt_newclient.env.j2
```

No changes needed in template files - they pull values from inventory/secrets.

## Step 4: Test
```bash
ansible newclient_dev_server -i inventory/newclient_dev.ini -m ping
```

## Step 5: Deploy
```bash
ansible-playbook -i inventory/newclient_dev.ini deploy.yml \
  --vault-password-file .vault_password_newclient_dev
```
