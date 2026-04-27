# Setup
## Overview
* Create cheap, persistent postgres (unmanaged on Fly)
* Create app with Claude
* Fly app deployment
* Github Action for auto-deployment

## Sprite
Create Fly Sprite:
`sprite create quip-dev`

Then set it up:
```
# https://docs.github.com/en/authentication/connecting-to-github-with-ssh/managing-deploy-keys#deploy-keys
ssh-keygen -t ed25519 -C "deploy-key-quip_cloud"

sudo apt install ripgrep

curl -sfL https://direnv.net/install.sh | bash
echo "eval \"\$(direnv hook zsh)\"" >> ~/.zshrc
eval "$(direnv hook zsh)"

curl -fsSL https://claude.ai/install.sh | bash
mkdir quip_cloud && cd quip_cloud
git init
git remote add origin git@github.com:alidaka/quip_cloud.git

claude
# ...
wget <that URL>

git clone git@github.com:alidaka/quip_cloud.git
```

## Database
Set the **environment variable** `DATABASE_URL`
```
# https://fly.io/docs/postgres/getting-started/create-pg-cluster/
mkdir quip-cloud-db && cd quip-cloud-db
fly postgres create

# https://fly.io/docs/postgres/connecting/connecting-external/
fly ips allocate-v4 --app quip-cloud-db-dev
# accept dedicated IPv4
fly config save --app quip-cloud-db-dev
```

## Reconnecting for development
```
sprite proxy --sprite quip-dev 4000
```

```
sprite console --sprite quip-dev
cd quip-dev
claude
```

```
sprite console --sprite quip-dev
mix phx.server
```

## Local execution
First-time:
```
cd source
nvm use 24 # or similar
mix setup
```

Then:
```
cd source
mix phx.server
```
