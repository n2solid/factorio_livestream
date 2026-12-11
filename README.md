# Factorio LiveStream HUD

Sistema completo para lives de **Factorio** com controle de métricas direto no jogo pela janela **LiveStream**, palco `16:9` no navegador para posicionar e renomear caixas, e overlay transparente para o **OBS Studio**.

## O que está incluído

- **Mod do Factorio (`mods/stream-stats-exporter_0.1.0`):** adiciona o botão **LiveStream** no topo esquerdo, janela com busca, **Marcar Tudo** e **Desmarcar Tudo**, e exporta os dados para `script-output/` (`stream-stats.json` e `catalog.json`).
- **Servidor e páginas web (`factorio-overlay`):** servidor Node.js rodando via Docker na porta `8085`, servindo o palco `16:9` (`/`) e o overlay transparente (`/overlay.html`), além de persistir o layout em `layout.json`.
- **Instalador automático (`install.sh`):** detecta o gerenciador de pacotes da distro Linux, instala dependências faltantes (como `git`, `curl` e Docker quando suportado), localiza a pasta do Factorio, copia os arquivos e sobe o container.

## Instalação no Linux

### 1. Baixar o projeto e executar o instalador

Abra o terminal no Linux e rode:

```bash
git clone https://github.com/n2solid/factorio_livestream.git
cd factorio_livestream
chmod +x install.sh
./install.sh
```

*(Caso você não tenha o `git` instalado ou prefira baixar manualmente, baixe o `.zip` do repositório no GitHub, extraia a pasta, abra o terminal dentro dela e rode `chmod +x install.sh && ./install.sh`.)*

### 2. Observações sobre outras distribuições Linux

- Se o seu usuário ainda não estiver com o grupo docker ativo na sessão atual, o ./install.sh adiciona o usuário ao grupo e pede para reiniciar o computador (sudo reboot). Após reiniciar, rode ./install.sh novamente para copiar os arquivos e subir o container.
- O script tenta instalar dependências automaticamente via `apt`, `dnf`, `pacman` ou `zypper`.
- Se você usar uma distribuição diferente, um sistema imutável/atômico ou o gerenciador não for reconhecido automaticamente, instale o **Docker** (e o plugin/comando Compose, se aplicável) conforme a documentação da sua distro e execute `./install.sh` novamente.
- Se o script adicionar seu usuário ao grupo `docker` pela primeira vez e der aviso de permissão no terminal atual, abra um novo terminal ou rode `newgrp docker` e execute `./install.sh` de novo.

## Como usar

### 1. Ativar o mod e escolher as métricas no jogo

1. Abra o **Factorio** e vá em **Mods**.
2. Certifique-se de que o mod **Factorio LiveStream HUD** (`stream-stats-exporter`) esteja ativado e reinicie o jogo se ele acabou de ser instalado.
3. Carregue seu save e clique no botão **LiveStream** no canto superior esquerdo.
4. Digite na caixa de busca para filtrar entidades, itens ou estatísticas de jogador, marque o que quiser exibir e use **Marcar Tudo** ou **Desmarcar Tudo** na parte inferior se precisar.
5. Clique no `X` para fechar a janela quando terminar.

### 2. Posicionar e renomear no palco 16:9

1. Abra `http://localhost:8085` no navegador.
2. Confira se o indicador no topo esquerdo está verde (**Factorio HUD — Palco 16:9**).
3. Arraste as caixas dentro da área `16:9` para onde desejar e clique em `✎` (ou dê duplo clique no título) para renomear uma caixa.
4. Se alguma caixa nova ficar fora de posição ou sobreposta após marcar várias de uma vez, clique em **Resetar Posições** no canto superior direito.
5. Se quiser filtrar por um jogador específico, use o seletor no topo direito.

### 3. Adicionar ao OBS Studio

1. No **OBS Studio**, vá em **Fontes** -> **`+`** -> **Navegador**.
2. Coloque a URL `http://localhost:8085/overlay.html` (você também pode usar o botão **Copiar Link do OBS** no painel web).
3. Defina a **Largura** e **Altura** de acordo com a resolução da sua live/canvas (por exemplo, `1920` x `1080`).
4. Deixe o CSS personalizado padrão para manter o fundo transparente.

## Solução de problemas rápida

- **Bolinha vermelha no painel `http://localhost:8085`:** verifique se o container está rodando (`docker ps`) e se você já entrou em um save com o mod ativo para gerar o `stream-stats.json` na pasta `script-output/` do Factorio.
- **Métrica marcada não apareceu logo na tela `16:9`:** aguarde alguns segundos para a leitura periódica atualizar e, se necessário, clique em **Resetar Posições** no painel web.
