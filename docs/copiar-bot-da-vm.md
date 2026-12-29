# Copiar o código do PointBot da VM para o GitHub

Hoje o código do bot (PointBot V3, Baileys) só existe na VM da Oracle, em `/opt/pointbot`.
Estes passos fazem uma cópia num repositório privado sem parar o bot: nada aqui reinicia o container
nem mexe na sessão do WhatsApp.

## 1. Criar o repositório (no navegador)
GitHub > New repository > nome `pointbot` > **Private** > sem README > Create.

## 2. Criar uma chave de acesso só para esse repositório
GitHub > Settings > Developer settings > Fine-grained tokens > Generate new token:
- Repository access: Only select repositories > `pointbot`
- Permissions: Contents > Read and write
- Expiration: 7 dias

Guarde o token só até o passo 5. Não cole o token em lugar nenhum além do terminal.

## 3. Na VM, ver o que tem na pasta
```bash
cd /opt/pointbot
ls -la
du -sh * .[!.]* 2>/dev/null
```

## 4. Dizer ao git o que NUNCA sobe
Crie o arquivo `.gitignore` em `/opt/pointbot` (se já existir, confira se tem estas linhas):
```bash
cat >> .gitignore <<'EOF'
# sessão do WhatsApp e segredos: nunca vão para o GitHub
sessions/
auth*/
*creds*.json
secrets/
*.key
*.pem
.env
.env.*
!.env.example
# gerado ou temporário
node_modules/
data/cache*
logs/
*.log
backups/
EOF
```

## 5. Conferir e enviar
```bash
cd /opt/pointbot
git init -b main
git add .
git status            # confira a lista: nenhum arquivo de sessions/, secrets/ ou .env pode aparecer
git grep -n -i -E "api_key|apikey|token|senha|password|secret" -- . ':!*.md' || echo "nada encontrado"
```
Essa busca mostra muita coisa normal (a palavra token aparece no código). O que importa é uma chave de verdade escrita no arquivo, um texto longo de letras e números. Se achar uma, pare e me mande só o nome do arquivo (não a chave).

Se estiver tudo limpo:
```bash
git -c user.name="epilifcire-debug" -c user.email="epilifcire-debug@users.noreply.github.com" commit -m "PointBot V3: código da VM (sem sessão e sem segredos)"
git push https://github.com/epilifcire-debug/pointbot.git main
```
Quando pedir usuário, use `epilifcire-debug`; quando pedir senha, cole o token do passo 2.
O git não guarda o token, porque o endereço foi digitado direto no push.

## 6. Depois
- Apague o token no GitHub (Fine-grained tokens > Delete), se não for usar de novo.
- Me avise que subiu: aí eu reviso o código do bot com os padrões do efcsys-skills, só lendo.
