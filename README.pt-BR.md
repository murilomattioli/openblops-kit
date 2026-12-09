# 🎮 OpenBLOPS Kit

[English](README.md) · **Português (Brasil)**

**Tela dividida local no Call of Duty: Black Ops para PC: dois jogadores, dois controles, uma tela.**

<img src="docs/img/steam-page.jpg" alt="O jogo na biblioteca do Steam, com a logo do Black Ops e o selo SPLIT-SCREEN" width="100%">

A versão de Xbox 360 do Black Ops tinha tela dividida; a de PC nunca teve. Este kit instala o
[OpenBLOPS-NX](https://github.com/HDErick/OpenBLOPS-NX), uma reconstrução do Black Ops feita pela comunidade que roda nativo
no Windows e tem tela dividida local, em cima da cópia que você já tem no Steam. Um único instalador deixa o jogo em janela
sem borda na resolução e na taxa de atualização do seu monitor (assim o `Alt+Tab` funciona sem travar), adiciona o jogo à
biblioteca do Steam e cria os atalhos para tela dividida e para jogar online por IP.

**Conteúdo:** [Requisitos](#-requisitos) ·
[Instalação](#-instalação) ·
[O Windows bloqueou o instalador](#-o-windows-bloqueou-o-instalador) ·
[Jogar em tela dividida](#-jogar-em-tela-dividida) ·
[Jogar online](#-jogar-online) ·
[Solução de problemas](#-solução-de-problemas) ·
[Avançado](#-avançado) ·
[Aspectos legais e licença](#-aspectos-legais-e-licença)

---

## ✅ Requisitos

- 💻 Windows 10 ou 11, com internet durante a instalação.
- 🕹️ [Call of Duty: Black Ops](https://store.steampowered.com/app/42700/?l=brazilian) instalado pelo
  [Steam](https://store.steampowered.com/about/?l=brazilian). Os pacotes de mapas de zumbis (DLC) funcionam, se você tiver.
- 🎮 Dois controles. Controles de Xbox funcionam direto
  ([como ligar um](https://support.xbox.com/pt-BR/help/hardware-network/controller/connect-xbox-wireless-controller-to-pc)).

---

## 📥 Instalação

### 1. Baixar e extrair

[![Baixar ZIP](https://img.shields.io/badge/Baixar-ZIP-2ea44f?style=for-the-badge&logo=github)](https://github.com/murilomattioli/openblops-kit/releases/latest/download/openblops-kit.zip)

O botão sempre baixa a versão mais recente ([todas as versões](https://github.com/murilomattioli/openblops-kit/releases)).

Clique com o botão direito no ZIP → **Extrair Tudo** ([ajuda](https://support.microsoft.com/pt-br/windows/zip-and-unzip-files-8d28fa72-f2f9-712f-67df-f80cf89fd4e5)).

### 2. Rodar o instalador

Clique duas vezes em **`install`** na pasta extraída. Escolha o idioma (**English**, **Português (Brasil)** ou
**Español**) e clique em **Continuar**.

<img src="docs/img/lang-pt-BR.png" alt="Janela de escolha de idioma com Português (Brasil), English e Español" width="420">

Se o Steam estiver aberto, o instalador pede para fechá-lo por um instante: digite **`S`** e aperte **`Enter`**. Quando
aparecer **Pronto**, aperte qualquer tecla.

<img src="docs/img/installer.png" alt="A janela do instalador depois de uma instalação concluída" width="760">

> Se o Windows mostrar *"O Windows protegeu o computador"*, clique em **Mais informações** → **Executar assim mesmo**.
> Se ele disser *"O controle inteligente de aplicativos bloqueou um aplicativo"*, veja [O Windows bloqueou o instalador](#-o-windows-bloqueou-o-instalador).

### 3. Abrir o jogo

Use **Black Ops Zumbis** ou **Black Ops Multiplayer** na Área de Trabalho, na biblioteca do Steam ou em
**Menu Iniciar → Black Ops (OpenBLOPS)**. O jogo abre direto. O resto (entrar numa partida online, seu IP, quem usa
cada controle, reportar problema) fica no painel do kit: aperte **`F6`** dentro do jogo.

<img src="docs/img/shortcuts.png" alt="Atalhos Black Ops Multiplayer e Black Ops Zumbis" height="120"> &nbsp;
<img src="docs/img/steam-library.png" alt="Os jogos na biblioteca do Steam" width="420">

Na primeira vez, o Firewall do Windows pergunta sobre o acesso à rede. Clique em **Permitir** (necessário para jogar online).

<img src="docs/img/firewall.png" alt="Pedido do Firewall do Windows para o openblops.exe" width="320">

### 4. Atualizações

Os atalhos abrem primeiro um pequeno iniciador. Quando sai uma versão nova do kit, ele pergunta se quer atualizar: clique
em **Atualizar e jogar** e o jogo abre logo em seguida. Sem internet, o jogo só abre. Instalações anteriores à v1.2.0
precisam rodar o `install` mais uma vez para ganhar o iniciador. Se uma atualização mudar os jogos do kit no Steam, o
iniciador oferece **Atualizar o Steam** depois que você fecha o jogo: o Steam fecha e reabre em alguns segundos, e os
atalhos da Área de Trabalho também são atualizados.

<img src="docs/img/update-pt-BR.png" alt="Janela de atualização: Tem versão nova do kit, com os botões Agora não e Atualizar e jogar" width="420">

---

## 🔒 O Windows bloqueou o instalador

Se o Windows disser **"O controle inteligente de aplicativos bloqueou um aplicativo"**, o **Controle inteligente de
aplicativos** do Windows 11 está ligado. Ele bloqueia programas sem assinatura digital, e isso inclui este kit e o jogo.
Ele não tem exceção por programa, então precisa ficar desligado para jogar. O antivírus do Windows (Microsoft Defender)
continua ligado.

1. Aperte **`Win`+`R`**, cole a linha abaixo e aperte **`Enter`**. Ela abre a tela do Controle inteligente de aplicativos.

   ```text
   windowsdefender://smartapp
   ```

   (Ou: **Segurança do Windows** → **Controle de aplicativos e do navegador** → **Configurações do Controle inteligente
   de aplicativos**.)
2. Escolha **Desativado** e confirme se o Windows perguntar.

   <img src="docs/img/smart-app-control.png" alt="Tela do Controle inteligente de aplicativos com a opção Desativado destacada" width="440">
3. Rode o **`install`** de novo.

> No Windows 11 atualizado desde abril de 2026, dá para religar depois na mesma tela, mas o jogo não abre enquanto ele
> estiver ligado. Em versões mais antigas, desligar não tem volta sem reinstalar o Windows
> ([detalhes](https://blog.topedia.com/posts/smart-app-control-in-windows-11-can-now-be-re-enabled-without-reinstalling)).

Se o instalador chegar a rodar com o Controle inteligente ligado, ele mostra estes passos e abre a tela para você.

---

## 🧟 Jogar em tela dividida

1. Ligue um controle para o jogador 2. Com **um controle**, o jogador 1 usa teclado e mouse e o jogador 2 o controle.
   Com **dois**, cada jogador fica com um controle (o teclado continua com o jogador 1).
2. Abra **Black Ops Zumbis** → **ZOMBIES** → **SPLIT SCREEN** e escolha um mapa.
3. Para ver ou trocar quem usa cada controle, aperte **`F6`** → **Controles**. A troca vale na hora, sem reiniciar.

<img src="docs/img/hub-controls-pt-BR.png" alt="Painel do kit, aba Controles: jogador 1 no teclado e mouse, jogador 2 no Controle 1" width="420">

<img src="docs/img/zombies-menu.jpg" alt="Menu de zumbis com a opção SPLIT SCREEN destacada" width="480">

> A tela dividida funciona nos mapas de **zumbis** e de **multiplayer**, não na campanha, e é marcada como experimental no
> OpenBLOPS-NX.

---

## 🌍 Jogar online

Cada jogador precisa do próprio PC com o kit instalado, e **todos precisam da mesma versão do kit**
(compare o [`VERSION.txt`](VERSION.txt)). A conexão é pelo IP, pela internet ou por uma rede local virtual como o
[Radmin VPN](https://www.radmin-vpn.com/). O **SERVER BROWSER** fica vazio nesta compilação: ele precisa de um servidor da
comunidade, e nenhum está configurado.

1. **Todos os jogadores:** instalem o Radmin VPN e entrem na mesma rede.
2. **Host:** abre **Black Ops Zumbis** → **ZOMBIES** → **Online** → **HOST MATCH - ZOMBIES** (ou **HOST MATCH** no
   multiplayer), escolhe um mapa e inicia. Ignore qualquer aviso de "directory". Depois aperta **`F6`**: a aba
   **Online** mostra **Seu IP** com o botão **Copiar**. Mande para os amigos.
3. **Quem vai entrar:** abre o jogo, aperta **`F6`**, cola ou digita o IP do host em **Entrar numa partida** e clica em
   **Entrar**. O **Colar** extrai o IP mesmo de dentro de uma frase, a seta lista os IPs recentes com datas, e o **×**
   remove um IP salvo. Não precisa do console, do lobby nem do **FIND MATCH**.

   <img src="docs/img/hub-online-pt-BR.png" alt="Painel do kit, aba Online: campo do IP do host com Entrar, e Seu IP com Copiar" width="420">

   **IP errado ou partida ainda não criada?** Antes de conectar, o painel confere se alguma partida responde naquele IP.
   Se não responder, avisa em vermelho e continua aberto para você corrigir. Clique em **Entrar** de novo para tentar
   mesmo assim.

   **Trocar de host:** aperte **`F6`** de novo a qualquer momento e entre em outro IP, sem reiniciar o jogo.

> Dica: entre no começo da rodada 1 para já nascer na rodada 2. Quem entra no meio assiste até a próxima rodada.

<details>
<summary><b>🔌 Não consigo conectar</b></summary>

- Teste o Radmin no PC de quem vai entrar (troque o IP):

  ```powershell
  ping 26.0.0.1
  ```

- No PC de quem hospeda, o Firewall do Windows precisa liberar o `openblops.exe` (o **Permitir** da primeira vez que o jogo
  abriu). Use o mesmo jogo dos dois lados: zumbis com zumbis, multiplayer com multiplayer.
- **O `F6` não faz nada:** outro programa está usando o `F6`, ou o jogo não foi aberto por um atalho do kit. Como
  alternativa, abra o console com a tecla **abaixo do `Esc`** (à esquerda do `1`; no teclado brasileiro, a das aspas
  `'`) e rode os três comandos numa linha só (troque pelo IP):

  ```text
  set onlinegame 0; set systemlink 1; connect 26.0.0.1:3074
  ```

  Se a partida tiver senha, rode antes `password <a senha>`.

</details>

**Mesma conta do Steam em dois PCs:** o Steam deixa só um computador por vez abrir jogos de uma conta. No segundo PC, abra
pelo **Menu Iniciar → Black Ops (OpenBLOPS)**, que inicia o jogo direto, sem passar pelo Steam.

---

## 🆘 Solução de problemas

<details>
<summary><b>🎮 Um controle não responde</b></summary>

- **Controle de Xbox:** tente outra porta USB ou siga o
  [guia do Xbox](https://support.xbox.com/pt-BR/help/hardware-network/controller/connect-xbox-wireless-controller-to-pc).
- **Controles de PlayStation, Switch ou outros:** abra pelo atalho da **Área de Trabalho** (ele inicia o jogo pelo Steam).
  No Steam, abra **Configurações → Controle** e ative o suporte ao seu tipo de controle. Para trocar os botões, clique com o
  botão direito no jogo na biblioteca → **Gerenciar → Disposição do controle** (*Controller layout*), ou aperte
  **`Shift`+`Tab`** dentro do jogo.

</details>

<details>
<summary><b>💥 O jogo trava com Alt+Tab</b></summary>

Desde a v1.3.0 o jogo roda numa janela sem borda, e o `Alt+Tab` não derruba mais o jogo. Instalações anteriores à
v1.3.0 (ou feitas com `-ExclusiveFullscreen`) ainda usam tela cheia exclusiva: atualize pelo iniciador ou rode o
`install` de novo sem essa opção.

</details>

<details>
<summary><b>⬛ Tela preta depois que a partida acaba</b></summary>

É um problema conhecido desta versão no jogo online: quando todos caem, o servidor reinicia o mapa e quem entrou pode
ficar em "Waiting for server to load new map..." enquanto o host vê a tela preta. Feche o jogo nos dois PCs e crie uma
partida nova. Para evitar, entre no começo da rodada 1, para o host não ficar sozinho.

</details>

<details>
<summary><b>🐛 O jogo fechou com erro ou quero reportar um problema</b></summary>

Se o jogo fechar com erro, o iniciador pergunta se você quer enviar um relatório com os logs do jogo. O seu nome de
usuário do Windows, o nome do PC e parte dos IPs são removidos automaticamente. Não precisa de conta no GitHub: o
relatório vira uma [issue](https://github.com/murilomattioli/openblops-kit/issues) com um clique. Se o envio
falhar, o kit salva um `.zip` dos logs na Área de Trabalho e abre o formulário do GitHub já preenchido.

<img src="docs/img/crash-pt-BR.png" alt="Janela de relatório de erro com descrição opcional e aviso de privacidade" width="420"> &nbsp;
<img src="docs/img/thanks-pt-BR.png" alt="Janela pós-jogo com opções para dar estrela no GitHub ou reportar problema" width="420">

Você também pode apertar **`F6`** dentro do jogo → **Ajuda** → **Reportar problema** a qualquer momento.

<img src="docs/img/hub-help-pt-BR.png" alt="Painel do kit, aba Ajuda: reportar problema, guia do kit e estrela no GitHub" width="420">

</details>

<details>
<summary><b>🌐 Como trocar o idioma do kit?</b></summary>

Rode o `install` de novo com `-Language`, ou apague o arquivo `language.txt` dentro de `%LOCALAPPDATA%\OpenBLOPS-Kit`
para o iniciador perguntar de novo na próxima abertura:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Language pt-BR
```

Valores aceitos: `en`, `pt-BR`, `es`.

</details>

<details>
<summary><b>🔍 O instalador não acha o jogo</b></summary>

O instalador procura o jogo em todos os discos, nas bibliotecas do Steam daquele PC e nas pastas comuns do Steam. Se
mesmo assim não achar, abre uma janela: escolha a pasta **Call of Duty Black Ops** (a que tem o `BlackOps.exe`) ou qualquer
pasta acima dela, como `steamapps\common`.

Confira antes se o [Black Ops está instalado pelo Steam](https://store.steampowered.com/app/42700/?l=brazilian).

Para pular a busca, abra o **PowerShell** na pasta do kit e indique a pasta do jogo (troque pelo seu caminho):

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -GameDir "<pasta do jogo>"
```

</details>

<details>
<summary><b>🖥️ Resolução ou taxa de atualização errada (ou monitor novo)</b></summary>

Rode o instalador de novo; ele lê o monitor principal a cada vez.

Para escolher um modo específico, abra o **PowerShell** na pasta do kit:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Resolution 2560x1440 -Refresh 144
```

</details>

<details>
<summary><b>📁 Onde ele foi instalado?</b></summary>

Cole isto na barra de endereço do Explorador de Arquivos:

```text
%LOCALAPPDATA%\OpenBLOPS-Kit
```

</details>

<details>
<summary><b>🧹 Desinstalar</b></summary>

Clique duas vezes em **`uninstall`**. A sua cópia do jogo no Steam não é tocada, e as configurações e o progresso ficam.

Para apagar também as configurações e o progresso:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -RemoveSaves
```

</details>

---

## 🔧 Avançado

<details>
<summary>O que o instalador faz, opções e como recompilar</summary>

**O que ele faz**

- Acha o Black Ops em qualquer disco (bibliotecas do Steam, depois pastas comuns do Steam; uma janela para escolher a
  pasta se as duas falharem) e instala em `%LOCALAPPDATA%\OpenBLOPS-Kit`.
  `main` e `zone` são links para a pasta do jogo, que nunca é copiada nem alterada.
- Abre em janela sem borda (`r_noBorder 1`) na resolução e na taxa de atualização do monitor principal, com o limite de
  FPS igual à taxa de atualização, para o `Alt+Tab` não derrubar o jogo. Use `-ExclusiveFullscreen` para tela cheia exclusiva.
- Gera o ícone e a logo de tela dividida na hora da instalação, a partir do ícone do `BlackOps.exe` e da arte que o Steam já
  guarda do jogo. Nenhum arquivo do jogo fica neste repositório; `docs/img` só tem as capturas usadas aqui.
- Adiciona **Black Ops Zumbis** e **Black Ops Multiplayer** ao Steam como jogos fora
  da Steam (capa, banner, logo, ícone) e antes faz backup do `shortcuts.vdf` em `backup\`. O Steam é fechado e reaberto para isso.
- Todos os atalhos abrem o `launch.ps1`, que consulta a release mais recente no GitHub, oferece a atualização
  (`install.ps1 -Update` troca só os arquivos do kit, sem mexer no Steam nem nos atalhos), escolhe o controle do jogador 2
  (`+set splitguest_controller`), abre o jogo e espera ele fechar. Enquanto o jogo roda, o `F6` abre o painel do kit,
  que grava em `kit-command.txt`; o jogo (patch `0003`) lê esse arquivo a cada ¼ de segundo e só executa `connect`,
  `disconnect`, `reconnect`, `password`, `set onlinegame`, `set systemlink` e `splitguest_controller`. Os atalhos do Menu Iniciar abrem direto; os da Área de Trabalho abrem pelo Steam (para o Steam Input).
- Arquivos opcionais em `%LOCALAPPDATA%\OpenBLOPS-Kit`: `noupdate` (desliga verificação de atualização), `noreport`
  (desliga perguntas pós-jogo), `autoreport` (envia relatórios de crash sem perguntar), `nofeedback` (desliga a janela de
  feedback), `nosteamrefresh` (nunca oferece atualizar a biblioteca do Steam). A pasta `setup\` guarda uma cópia do
  instalador, para o iniciador atualizar as entradas do Steam (`install.ps1 -SteamRefresh`) sem o zip. O resultado das atualizações fica em `update.log`, os IPs recentes em `hosts.txt`, o controle do jogador 2 em `controller-p2.txt` e o idioma em `language.txt`.
- Os relatórios de crash passam por um pequeno Cloudflare Worker ([`relay\`](relay)), que guarda a chave do GitHub; por
  isso nenhuma chave vai no kit. Ele só aceita relatórios no formato do kit, até 3 por hora por endereço.

**Opções**

| Opção | Efeito |
|---|---|
| `-Language en\|pt-BR\|es` | Define o idioma do kit e dos atalhos sem perguntar |
| `-GameDir "<caminho>"` | Usa esta pasta do jogo em vez de procurar |
| `-InstallDir "<caminho>"` | Pasta de instalação (padrão `%LOCALAPPDATA%\OpenBLOPS-Kit`) |
| `-Resolution 1920x1080` | Resolução da janela (padrão: monitor principal) |
| `-Refresh 165` | Taxa de atualização e limite de FPS (padrão: monitor principal) |
| `-ExclusiveFullscreen` | Usa a tela cheia exclusiva original em vez da janela sem borda |
| `-NoSteam` | Não mexe no Steam; os atalhos da Área de Trabalho abrem direto |
| `-Yes` | Fecha o Steam sem perguntar |

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoSteam -Yes
```

**Recompilar os executáveis**

`bin\` tem os executáveis compilados; o [`VERSION.txt`](VERSION.txt) mostra o commit de origem, os patches do kit e o
SHA-256 de cada um. A pasta [`patches\`](patches) tem as correções do kit sobre o projeto original
(`0001-cgame-fallback-for-missing-com_maxclients.patch`, `0002-borderless-window-r_noBorder.patch`, `0003-kit-command-file.patch` e
`0004-splitscreen-keep-player-two-pad.patch`); o
`build-from-source.ps1` aplica todas, em ordem.
Para recompilar, você precisa do [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/pt-br/downloads/) com
a carga de trabalho de C++, e do git:

```powershell
powershell -ExecutionPolicy Bypass -File .\build-from-source.ps1
```

Use `-Commit <hash>` para compilar outro commit do projeto original. Todos que jogam online juntos precisam da mesma versão.

</details>

---

## 📜 Aspectos legais e licença

- Este kit é um projeto da comunidade. **Não tem ligação com a Activision nem com a Valve, nem é aprovado por elas.**
  Call of Duty e Black Ops são marcas da Activision Publishing, Inc.; Steam é marca da Valve Corporation.
- O kit não inclui nenhum arquivo do jogo. Cada jogador precisa da própria
  [cópia do Black Ops na Steam](https://store.steampowered.com/app/42700/).
- Os arquivos do próprio kit (instalador, iniciador, scripts, relay e documentação) estão sob a [Licença MIT](LICENSE).

**Partes de terceiros**

| Parte | Onde | Licença |
|---|---|---|
| [OpenBLOPS-NX](https://github.com/HDErick/OpenBLOPS-NX) | `bin\OpenBLOPS.exe`, `bin\OpenBLOPS-MP.exe` | GPL-3.0 ([`bin/LICENSE-OpenBLOPS-GPL3.txt`](bin/LICENSE-OpenBLOPS-GPL3.txt)) |
| Patches do kit sobre o OpenBLOPS-NX | [`patches\`](patches) | GPL-3.0, como o código que alteram |
| Steamworks API (`steam_api.dll`) | Não vem no kit; o instalador baixa do código do OpenBLOPS-NX no commit fixado e confere o SHA-256 | © Valve Corporation, redistribuível do Steamworks |
| DirectX SDK, 7-Zip | Baixados só pelo `build-from-source.ps1` | Licenças próprias; não vêm no kit |

**Código-fonte dos executáveis:** o [`VERSION.txt`](VERSION.txt) mostra o commit exato do projeto original e os patches
usados. O código original está no [GitHub](https://github.com/HDErick/OpenBLOPS-NX), os patches estão neste repositório
e o `build-from-source.ps1` recompila os mesmos executáveis (veja [Avançado](#-avançado)).

**Relatórios de crash e privacidade**

- O relatório só é enviado depois que você confirma, a menos que você crie o arquivo `autoreport`.
- Antes do envio, o kit remove dos logs o seu nome de usuário do Windows, o nome do PC e parte de cada IP.
- O relatório vira uma [issue](https://github.com/murilomattioli/openblops-kit/issues) **pública** no GitHub. Não escreva
  dados pessoais na descrição.
- O relay usa o seu endereço IP só para limitar envios por hora e por dia; esses contadores expiram em cerca de um dia.
