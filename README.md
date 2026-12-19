# Baixador (app iOS)

App nativo para iPhone. Cola o link do TikTok, confere o vídeo e salva direto em **Fotos**, em alta qualidade e sem marca d'água.

O app não baixa sozinho: ele conversa com o **site Baixador de TikTok** (o projeto `baixador-tiktok`). Publique o site primeiro e anote o endereço, por exemplo `meu-baixador.onrender.com`.

## 1. Gerar o .ipa (na nuvem, sem Mac)

1. Crie um repositório novo no GitHub e envie o conteúdo desta pasta, incluindo a pasta oculta `.github`.
2. No repositório, abra **Actions > Gerar IPA > Run workflow**.
3. Espere uns 5 minutos. Quando ficar verde, abra a execução e baixe o arquivo **Baixador-ipa** (vem num zip com o `Baixador.ipa` dentro).

Repositório público não gasta nada. Em repositório privado, a conta grátis tem minutos suficientes para algumas compilações por mês.

## 2. Instalar no iPhone

O `.ipa` sai **sem assinatura**, então precisa ser assinado na hora de instalar. Com Apple ID gratuito, a assinatura vale **7 dias**; depois é só reinstalar. Com conta de desenvolvedor paga (US$ 99/ano), vale 1 ano.

- **AltStore** ou **Sideloadly**: instalam no iPhone e assinam com seu Apple ID. Os dois precisam de um computador (Windows ou Mac) pelo menos na primeira vez.
- **TrollStore**, só em versões antigas do iOS que ainda suportam: instala sem prazo de validade.

## 3. Primeiro uso

1. Abra o app. Ele pede o **endereço do servidor** (e o código de acesso, se você definiu um no site).
2. No TikTok: **Compartilhar > Copiar link**.
3. No app, toque em **Colar**, confira o vídeo e toque em **Baixar e salvar em Fotos**.

## Se não compilar

Abra a execução com erro em **Actions**, copie as últimas linhas vermelhas e me mande.
