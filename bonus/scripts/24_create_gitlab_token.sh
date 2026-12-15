#!/usr/bin/bash
set -e

TOKEN_FILE="$HOME/.gitlab-lab-token"
API="http://gitlab.localhost:8888/api/v4"

# Jeton 
if [ -s "$TOKEN_FILE" ] && curl -sf --header "PRIVATE-TOKEN: $(cat "$TOKEN_FILE")" "$API/user" >/dev/null; then
  echo "Jeton existant et valide : $TOKEN_FILE"
  exit 0
fi

GITLAB_TOKEN="glpat-$(openssl rand -hex 20)"
sudo kubectl -n gitlab exec deploy/gitlab -- gitlab-rails runner "
user = User.find_by_username('root')
token = user.personal_access_tokens.create!(name: 'lab-gitops-$(date +%s)', scopes: ['api', 'write_repository'], expires_at: 30.days.from_now)
token.set_token('${GITLAB_TOKEN}')
token.save!
puts 'Jeton cree, expire le ' + token.expires_at.to_s
"

# installation du TOKEN_FILE
install -m 600 /dev/null "$TOKEN_FILE"
echo "$GITLAB_TOKEN" > "$TOKEN_FILE"
curl -s --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" "$API/user" | jq '{username, is_admin}'

