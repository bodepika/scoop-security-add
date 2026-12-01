# scoop-security-add

Um bucket pessoal do [Scoop](https://scoop.sh) que funciona como **catálogo de ferramentas de segurança
para Windows**, instaláveis uma a uma ou em **grupos**. Os grupos são metapackages: não copiam os
manifests oficiais, apenas dependem dos pacotes em
[ScoopInstaller/Main](https://github.com/ScoopInstaller/Main),
[Extras](https://github.com/ScoopInstaller/Extras),
[Java](https://github.com/ScoopInstaller/Java) e
[Nonportable](https://github.com/ScoopInstaller/Nonportable). Ferramentas que não têm manifest
oficial ganham um **manifest próprio** neste bucket (subfinder, httpx, John the Ripper) ou vêm do canal
oficial delas: o sqlmap do PyPI (`uv tool`) e o Claude Desktop pelo WinGet ou pelo instalador por usuário
da Anthropic. O mesmo script configura **plugins e skills do Claude Code**, incluindo as skills do
[Claude-Red](https://github.com/SnailSploit/Claude-Red) e do
[Anthropic-Cybersecurity-Skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills).

> Use estas ferramentas apenas em sistemas que você tem autorização para testar.

**Começo mais rápido numa máquina nova** (sem Scoop, Git ou WinGet; janela normal do PowerShell, sem admin):

```powershell
irm https://raw.githubusercontent.com/bodepika/scoop-security-add/main/setup.ps1 | iex
```

Ao terminar, ele abre **[Depois da instalação](docs/post-install.md)**: login no Claude, Npcap, Burp,
certificados de proxy, Oh My Posh e os outros passos únicos, além da lista do que foi instalado
(`-NoBrowser` não abre a página).

| Grupo | Título | Scoop | Script |
|---|---|---|---|
| `core` | Base | `scoop install scoop-security-add/core` | `.\scripts\install.ps1 -Group core` |
| `ai` | Claude | `scoop install scoop-security-add/ai` (só o Claude Code) | `.\scripts\install.ps1 -Group ai` |
| `terminal` | Terminal | `scoop install scoop-security-add/terminal` | `.\scripts\install.ps1 -Group terminal` |
| `web` | Web e Proxy | `scoop install scoop-security-add/web` (sem Burp e sqlmap) | `.\scripts\install.ps1 -Group web` |
| `recon` | Rede e Reconhecimento | `scoop install scoop-security-add/recon` | `.\scripts\install.ps1 -Group recon` |
| `passwords` | Senhas e Hashes | `scoop install scoop-security-add/passwords` | `.\scripts\install.ps1 -Group passwords` |
| `reversing` | Engenharia Reversa | `scoop install scoop-security-add/reversing` | `.\scripts\install.ps1 -Group reversing` |
| `utilities` | Utilidades | `scoop install scoop-security-add/utilities` | `.\scripts\install.ps1 -Group utilities` |
| `claude-extensions` | Plugins e Skills do Claude Code | `scoop install scoop-security-add/claude-extensions` (só Claude Code + Git) | `.\scripts\install.ps1 -Group claude-extensions` |
| `claude-tools` | Ferramentas de Token e Contexto do Claude Code | `scoop install scoop-security-add/claude-tools` (RTK, uv, Claude Code, Git) | `.\scripts\setup-claude.ps1` |
| `all` | Ambiente Completo | `scoop install scoop-security-add/all` (só as ferramentas do Scoop) | `.\scripts\install.ps1 -Group all` |

## Requisitos

- Windows 10 2004 (build 19041) ou mais novo, x64 ou ARM64 (várias ferramentas só têm build x64; veja [Arquiteturas](#arquiteturas)).
- Windows PowerShell 5.1 ou PowerShell 7+.
- [Scoop](https://scoop.sh). O `bootstrap.ps1 -InstallScoop` instala para você.
- Git. O Scoop precisa dele para adicionar buckets; o `bootstrap.ps1` instala `main/git` quando falta.
- Para o Claude Desktop: [WinGet / App Installer](https://aka.ms/getwinget), que já vem no Windows 10/11 atual,
  **ou** o instalador oficial por usuário da Anthropic (rota sem WinGet).
- Para os plugins: Claude Code (`main/claude-code`, instalado automaticamente) e Git.
- Não precisa de administrador. Rode tudo num shell **normal** (sem elevação). As exceções são o
  **Burp Suite** (`nonportable/burp-suite-np`) e o **Npcap**, que pedem admin; veja
  [Ferramentas que precisam de admin](#ferramentas-que-precisam-de-admin).

## Início rápido

### Opção A: só Scoop

```powershell
scoop bucket add extras
scoop bucket add java
scoop bucket add nonportable
scoop bucket add scoop-security-add https://github.com/bodepika/scoop-security-add
scoop install scoop-security-add/web
```

> O bucket **precisa** ser adicionado com o nome `scoop-security-add`. O `scoop-security-add/all` depende
> de `scoop-security-add/core`, `scoop-security-add/web` e assim por diante, e os grupos `recon` e
> `passwords` dependem dos manifests próprios `scoop-security-add/subfinder`, `/httpx` e `/john`. Os buckets
> `extras`, `java` e `nonportable` também precisam existir, senão o Scoop para com `Bucket 'extras' not added`.

Instale qualquer grupo:

```powershell
scoop install scoop-security-add/core
scoop install scoop-security-add/web
scoop install scoop-security-add/recon
scoop install scoop-security-add/passwords
scoop install scoop-security-add/reversing
scoop install scoop-security-add/all
```

Um metapackage instala só a parte **Scoop** de um grupo. Depois de instalado, as notas dele listam o que
ainda falta (sqlmap, Claude Desktop, plugins, skills, e o Burp, que precisa de admin).

### Opção B: instalação completa com os scripts (Scoop + uv + Claude Desktop + plugins e skills do Claude)

Com o bucket adicionado (opção A), os scripts já estão no disco:

```powershell
& "$env:USERPROFILE\scoop\buckets\scoop-security-add\scripts\install.ps1" -Group all
```

Numa máquina sem nada, o `setup.ps1` faz tudo em uma linha. Ele baixa este repositório como ZIP (sem Git),
instala o Scoop se precisar e roda o `install.ps1`:

```powershell
irm https://raw.githubusercontent.com/bodepika/scoop-security-add/main/setup.ps1 | iex
```

Sem opções, ele abre um checklist: setas para mover, Espaço para marcar uma ferramenta (ou um grupo inteiro
na linha do título), `A`/`N` para todos/nenhum, Enter para instalar, Esc para cancelar.
Com opções, por exemplo só alguns grupos e sem WinGet:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/bodepika/scoop-security-add/main/setup.ps1))) -Group web,recon -NoWinGet
```

O `setup.ps1` aceita `-Group` (padrão `all`), `-Include`, `-Exclude`, `-NoWinGet` e `-Update`. Ele nunca fecha
o seu shell, e rodar de novo é seguro porque o que já está instalado é pulado.

Ou a partir de um clone deste repositório:

```powershell
git clone https://github.com/bodepika/scoop-security-add
cd scoop-security-add
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
.\scripts\bootstrap.ps1 -InstallScoop
.\scripts\install.ps1 -Group all
```

## Scripts

### `scripts/bootstrap.ps1`

Prepara o ambiente. Pode rodar quantas vezes quiser:

1. Procura o Scoop. Se faltar, mostra os comandos oficiais de instalação, ou instala o Scoop quando você
   passa `-InstallScoop`. Ele se recusa a instalar a partir de um shell elevado.
2. Instala `main/git` se o Git faltar.
3. Adiciona os buckets oficiais declarados em `groups.json` (`main`, `extras`, `java`, `nonportable`) e o
   bucket `scoop-security-add`. Buckets que já existem são pulados. Se um desses repositórios foi adicionado
   com *outro* nome, o script avisa e diz como corrigir.

```powershell
.\scripts\bootstrap.ps1                          # todos os buckets
.\scripts\bootstrap.ps1 -Bucket extras           # só extras (+ scoop-security-add)
.\scripts\bootstrap.ps1 -InstallScoop            # também instala o Scoop se faltar
.\scripts\bootstrap.ps1 -BucketSource C:\src\scoop-security-add   # testar um checkout local
```

### `scripts/install.ps1`

```powershell
.\scripts\install.ps1                            # checklist: escolha grupos e ferramentas
.\scripts\install.ps1 -Group all -Interactive    # checklist com 'all' pré-selecionado
.\scripts\install.ps1 -Group all -Exclude burp-suite,cybersecurity-skills   # um grupo menos algumas ferramentas
.\scripts\install.ps1 -Group terminal -Include claude-gui,nmap              # um grupo mais ferramentas avulsas
.\scripts\install.ps1 -Group web
.\scripts\install.ps1 -Group recon,passwords     # vários grupos; ferramentas repetidas são unificadas
.\scripts\install.ps1 -Group all -DryRun         # mostra o plano, não muda nada
.\scripts\install.ps1 -Group all -Update         # atualiza o que já está instalado
.\scripts\install.ps1 -Group web -ScoopOnly      # pula uv, Claude Desktop e plugins/skills
.\scripts\install.ps1 -Group ai -NoWinGet        # Claude Desktop pelo instalador oficial, nunca WinGet
.\scripts\install.ps1 -Group claude-extensions   # plugins + skills do Claude Code
```

O que ele faz:

1. Confere os nomes de grupo em `groups.json`. Um nome inválido sai com código 2 antes de qualquer mudança.
2. Roda o `bootstrap.ps1` para os buckets que os grupos escolhidos precisam.
3. Instala nesta ordem: ferramentas Scoop (com os pré-requisitos, como o JDK antes do ZAP e do Ghidra),
   ferramentas uv, skills do Claude, repositórios de skills, plugins do Claude, Claude Desktop.
   Uma ferramenta já instalada é **pulada**, ou atualizada se você passar `-Update`.
   Cada passo mostra o progresso `[n/total]`.
4. Registra o metapackage `scoop-security-add/<grupo>`. Depois, `scoop update <grupo>` pega ferramentas
   novas adicionadas ao grupo.
5. Mostra uma tabela de resumo.

| Código de saída | Significado |
|---|---|
| `0` | Tudo instalado ou já presente (itens `needs admin` não contam como falha) |
| `1` | Pelo menos uma ferramenta falhou (veja o resumo) |
| `2` | Argumentos inválidos ou pré-requisito faltando; nada foi instalado |

### `scripts/status.ps1`

Relatório somente leitura do que está instalado. Sai com 1 se algo estiver faltando.

```powershell
.\scripts\status.ps1                             # todos os grupos
.\scripts\status.ps1 -Group web -MissingOnly     # só o que falta no 'web'
```

### `scripts/setup-claude.ps1`

O pipeline de tokens/contexto do Claude Code (grupo `claude-tools`: RTK, Graphify, Headroom MCP, Ponytail,
Context Mode, Claude-Mem). Ele roda `install.ps1 -Group claude-tools` e depois mostra um relatório por
componente (`[OK]`, `[WARNING]`, `[FAILED]`, `[SKIPPED]`, `Result: SUCCESS / PARTIAL / FAILED`).

```powershell
.\scripts\setup-claude.ps1           # instala/configura o que falta e mostra o relatório
.\scripts\setup-claude.ps1 -Update   # também atualiza uv tools, plugins e pacotes Scoop
.\scripts\setup-claude.ps1 -Check    # só o relatório; não muda nada
```

| Componente | Instalado com | Configurado com |
|---|---|---|
| RTK | Scoop `main/rtk` | `rtk init -g --auto-patch --no-trust-filters` (hook PreToolUse global + `~/.claude/RTK.md`) |
| Graphify | `uv tool install --python 3.13 graphifyy` (pulado quando o `graphify` já está no PATH) | `graphify install` (skill do Claude Code; roda de novo no `-Update`) |
| Headroom | `uv tool install --python 3.13 "headroom-ai[mcp]"` | `headroom mcp install --agent claude` (só o servidor MCP) |
| Ponytail | `claude plugin install ponytail@ponytail --scope user` | marketplace `DietrichGebert/ponytail` |
| Context Mode | `claude plugin install context-mode@context-mode --scope user` | marketplace `mksglu/context-mode`; precisa de Node.js |
| Claude-Mem | `claude plugin install claude-mem@thedotmack --scope user` | marketplace `thedotmack/claude-mem`; precisa de Node.js |

Cada passo de configuração só roda quando a verificação dele diz que está faltando, então uma segunda
execução não muda nada. O pipeline **nunca** inicia o `headroom proxy` nem o `rtk-proxy`, nunca define
`ANTHROPIC_BASE_URL` (o install.ps1 falha se ele mudar) e nunca remove plugins, servidores MCP ou
marketplaces que não adicionou. Notas de design: [`docs/claude-code-pipeline.md`](docs/claude-code-pipeline.md).

### Ferramentas que precisam de admin

- **Burp Suite** usa o manifest `nonportable/burp-suite-np`, que roda o instalador da PortSwigger e exige um
  PowerShell elevado. Num shell normal, o `install.ps1` mostra `needs admin` (não é falha) e segue. Para
  instalar: abra o PowerShell como administrador e rode `scoop install nonportable/burp-suite-np`. Ele não
  entra no metapackage `web`, para que `scoop install scoop-security-add/web` funcione sem admin.
- **Npcap** (captura de pacotes para Wireshark e nmap) vem junto desses apps, mas o instalador dele precisa
  de admin. Veja [Depois da instalação](docs/post-install.md#5-npcap-captura-de-pacotes-recon-precisa-de-admin-uma-vez).

### Claude Desktop sem WinGet

O Claude Desktop normalmente é instalado pelo WinGet (`--scope user`). Quando o WinGet não existe, está
bloqueado por política, falha, ou você passa `-NoWinGet`, o `install.ps1` baixa o **instalador oficial por
usuário** da Anthropic (`Claude-<hash>.exe --silent`, publicado ao lado do MSIX em `downloads.claude.ai`),
confere a assinatura Authenticode e instala sem admin. O app é detectado seja qual for a rota usada, então
trocar de rota nunca instala duas vezes.

### Plugins e skills do Claude Code

O grupo `claude-extensions` (também parte do `all`) configura o Claude Code para o usuário atual:

- **Marketplaces** (de `claudeMarketplaces` em `groups.json`): `claude-plugins-official`
  ([anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official)),
  `anthropic-agent-skills` ([anthropics/skills](https://github.com/anthropics/skills)),
  `trailofbits` ([trailofbits/skills](https://github.com/trailofbits/skills)) e
  `anthropic-cybersecurity-skills` ([mukul975/Anthropic-Cybersecurity-Skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills)).
  Cada um só é adicionado se faltar (`claude plugin marketplace add`).
- **Plugins**: instalados com `claude plugin install <plugin>@<marketplace> --scope user`.
  Com `-Update`, o marketplace é atualizado primeiro e depois roda `claude plugin update`.
  - `cybersecurity-skills` traz 818 skills mapeadas para MITRE ATT&CK, NIST CSF 2.0, ATLAS e D3FEND. É grande:
    desative quando não precisar (`claude plugin disable cybersecurity-skills@anthropic-cybersecurity-skills`).
  - Da Trail of Bits: `burpsuite-project-parser`, `static-analysis`, `variant-analysis`, `insecure-defaults`,
    `cvss-scoring`, `fp-check` e `yara-authoring`.
  - Da Anthropic, além dos do repositório original: `claude-security`.
- **Repositórios de skills** (`"source": "claude-skill-repo"`): para repositórios de skills que não são
  plugins, como o [Claude-Red](https://github.com/SnailSploit/Claude-Red). O script faz um clone raso
  (`git clone --depth 1`) em `%LOCALAPPDATA%\scoop-security-add\skill-repos`, encontra cada pasta com `SKILL.md`
  e copia para `~/.claude/skills/<nome>` (ou `$env:CLAUDE_CONFIG_DIR\skills`). Ele registra quais pastas copiou:
  nunca sobrescreve uma skill que não criou, e no `-Update` busca a versão nova, substitui as cópias e remove
  as skills que saíram do repositório.
- **Skills pessoais**: ficam em `claude/skills/<nome>/` neste repositório e são copiadas para
  `~/.claude/skills/<nome>`. Uma cópia que você editou localmente não é sobrescrita sem `-Update`.

Reinicie o Claude Code depois de instalar, para ele carregar tudo. Para adicionar um plugin, crie uma entrada
com `"source": "claude-plugin"` e `"package": "<plugin>@<marketplace>"`; para um repositório de skills,
`"source": "claude-skill-repo"`, `"package": "<dono>/<repo>"` e, se as skills estiverem numa subpasta,
`"path"`. Veja [Adicionando uma ferramenta](#adicionando-uma-ferramenta).

## Ferramentas

A tabela abaixo é gerada a partir de [`groups.json`](groups.json).

<!-- BEGIN GENERATED TOOLS TABLE (tools/catalog.py generate) -->
| Grupo | Ferramenta | Descrição | Origem | Observações |
|---|---|---|---|---|
| `core` | [git](https://gitforwindows.org/) | Git for Windows (portátil); o Claude Code usa o Git Bash | Scoop `main/git` |  |
| `core` | [7zip](https://www.7-zip.org/) | Compactador de arquivos (wordlists, amostras, dumps) | Scoop `main/7zip` |  |
| `core` | [uv](https://docs.astral.sh/uv/) | Gerenciador de pacotes e ferramentas Python (instala o sqlmap, Graphify e Headroom) | Scoop `main/uv` |  |
| `core` | [jdk](https://adoptium.net/) | Eclipse Temurin JDK 25 (define JAVA_HOME); exigido pelo Ghidra e pelo ZAP | Scoop `java/temurin25-jdk` | O Ghidra exige JDK 25 no PATH; o ZAP aceita Java 17 ou mais novo. |
| `ai` | [claude-code](https://code.claude.com/) | Claude Code CLI (binário nativo oficial da Anthropic) | Scoop `main/claude-code` | Precisa do Git for Windows (Git Bash), que vem no grupo core. |
| `ai` | [claude-gui](https://claude.com/download) | Claude Desktop, instalador oficial da Anthropic | WinGet `Anthropic.Claude` ou instalador oficial por usuário | WinGet (--scope user) ou o instalador oficial por usuário (o MSIX exige admin por causa do serviço de sistema). Windows 10 2004 (19041) ou mais novo. |
| `terminal` | [windows-terminal](https://github.com/microsoft/terminal) | Windows Terminal (portátil) | Scoop `extras/windows-terminal` | Menu de contexto: reg import "$env:USERPROFILE\scoop\apps\windows-terminal\current\install-context.reg". |
| `terminal` | [oh-my-posh](https://ohmyposh.dev/) | Motor de temas para o prompt | Scoop `main/oh-my-posh` | Ative no seu perfil (oh-my-posh init pwsh \| Invoke-Expression) e instale uma Nerd Font; veja docs/post-install.md. |
| `web` | [zaproxy](https://www.zaproxy.org/) | OWASP ZAP: proxy de interceptação e scanner de aplicações web | Scoop `extras/zaproxy` | Precisa de Java 17+ (o jdk do grupo core é instalado antes). |
| `web` | [burp-suite](https://portswigger.net/burp/communitydownload) | Burp Suite (Community sem licença; Pro com licença) | Scoop `nonportable/burp-suite-np` (admin) | Manifest não portátil: precisa de um PowerShell como administrador ('scoop install nonportable/burp-suite-np'). Num shell normal o install.ps1 mostra 'needs admin' em vez de falhar, e o metapackage não o inclui. |
| `web` | [mitmproxy](https://mitmproxy.org/) | Proxy HTTPS interativo de linha de comando (mitmproxy, mitmdump, mitmweb) | Scoop `extras/mitmproxy` | Para interceptar HTTPS instale o certificado CA: abra http://mitm.it com o proxy ativo. |
| `web` | [sqlmap](https://sqlmap.org/) | Detecção e exploração automática de SQL injection | uv tool `sqlmap` | Não há manifest oficial no Scoop: instalado do PyPI com 'uv tool install sqlmap'. |
| `web` | [ffuf](https://github.com/ffuf/ffuf) | Fuzzer web rápido (diretórios, parâmetros, vhosts) | Scoop `main/ffuf` |  |
| `web` | [gobuster](https://github.com/OJ/gobuster) | Força bruta de URIs, subdomínios DNS e virtual hosts | Scoop `main/gobuster` |  |
| `web` | [nuclei](https://docs.projectdiscovery.io/tools/nuclei) | Scanner de vulnerabilidades baseado em templates YAML | Scoop `main/nuclei` | Baixe/atualize os templates com 'nuclei -update-templates'. Sem build ARM64 (roda emulado). |
| `recon` | [nmap](https://nmap.org/) | Scanner de portas e serviços | Scoop `main/nmap` | Para SYN scan e detecção de SO instale o Npcap como admin: "$env:USERPROFILE\scoop\apps\nmap\current\npcap.exe". |
| `recon` | [wireshark](https://www.wireshark.org/) | Análise de tráfego de rede | Scoop `extras/wireshark` | Para capturar pacotes instale o Npcap como admin (o instalador vem na pasta do app). Um único Npcap serve para nmap e Wireshark. |
| `recon` | [subfinder](https://github.com/projectdiscovery/subfinder) | Descoberta passiva de subdomínios (ProjectDiscovery) | Scoop `scoop-security-add/subfinder` | Manifest próprio deste bucket (não existe nos buckets oficiais). Chaves de API opcionais em %USERPROFILE%\.config\subfinder\provider-config.yaml. |
| `recon` | [httpx](https://github.com/projectdiscovery/httpx) | Sondagem HTTP rápida de hosts (status, título, tecnologias) da ProjectDiscovery | Scoop `scoop-security-add/httpx` | Manifest próprio deste bucket. Não confundir com o httpx do Python: se 'httpx' no PATH vier do pip, chame o executável pelo caminho do Scoop. Só x64. |
| `recon` | [amass](https://owasp.org/www-project-amass/) | OWASP Amass: mapeamento de superfície de ataque e descoberta de ativos | Scoop `main/amass` | Só x64 (roda emulado no ARM64). |
| `passwords` | [hashcat](https://hashcat.net/hashcat/) | Recuperação de senhas acelerada por GPU | Scoop `main/hashcat` | Precisa de driver de GPU atualizado (CUDA/OpenCL/HIP). Só x64. |
| `passwords` | [john](https://www.openwall.com/john/) | John the Ripper 1.9.0-jumbo-1 (build oficial da Openwall para Windows) | Scoop `scoop-security-add/john` | Manifest próprio deste bucket (não existe nos buckets oficiais). Inclui os *2john (zip2john, office2john, ...). Só x64. |
| `reversing` | [ghidra](https://ghidra-sre.org/) | Framework de engenharia reversa da NSA (disassembler + decompilador) | Scoop `extras/ghidra` | Precisa do JDK 25 no PATH (o jdk do grupo core é instalado antes). Só x64. |
| `reversing` | [x64dbg](https://x64dbg.com/) | Debugger x64/x32 para Windows | Scoop `extras/x64dbg` |  |
| `reversing` | [radare2](https://www.radare.org/n/radare2.html) | Framework de engenharia reversa de linha de comando | Scoop `main/radare2` |  |
| `reversing` | [cutter](https://cutter.re/) | Interface gráfica (Qt) para o Rizin | Scoop `extras/cutter` | Só x64. |
| `reversing` | [hxd](https://mh-nexus.de/en/hxd/) | Editor hexadecimal e de disco | Scoop `extras/hxd` |  |
| `reversing` | [dnspyex](https://github.com/dnSpyEx/dnSpy) | Debugger e editor de assemblies .NET (continuação do dnSpy) | Scoop `extras/dnspyex` |  |
| `reversing` | [sysinternals](https://learn.microsoft.com/sysinternals/) | Sysinternals Suite: Process Explorer, Procmon, Autoruns, Sigcheck e outros | Scoop `extras/sysinternals` | Algumas ferramentas (Procmon, drivers) pedem elevação na hora de rodar; aceite o EULA na primeira execução. |
| `utilities` | [cyberchef](https://gchq.github.io/CyberChef/) | Encode, decode, cripto e análise de dados rápida (offline) | Scoop `extras/cyberchef` |  |
| `utilities` | [keepassxc](https://keepassxc.org/) | Cofre de senhas offline | Scoop `extras/keepassxc` |  |
| `utilities` | [putty](https://www.chiark.greenend.org.uk/~sgtatham/putty/) | Cliente SSH/Telnet/serial (putty, plink, pscp, puttygen) | Scoop `extras/putty` |  |
| `utilities` | [winscp](https://winscp.net/) | Transferência de arquivos SFTP/SCP/FTP/WebDAV/S3 | Scoop `extras/winscp` |  |
| `claude-extensions` | [commit-commands](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/commit-commands) | Slash commands para commit, push e PR | Claude plugin `commit-commands@claude-plugins-official` |  |
| `claude-extensions` | [feature-dev](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/feature-dev) | Desenvolvimento guiado de features com agentes explorer/architect/reviewer | Claude plugin `feature-dev@claude-plugins-official` |  |
| `claude-extensions` | [code-review](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/code-review) | Revisão de pull requests com vários agentes | Claude plugin `code-review@claude-plugins-official` |  |
| `claude-extensions` | [pr-review-toolkit](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/pr-review-toolkit) | Agentes especializados de revisão de PR (testes, erros, tipos, comentários) | Claude plugin `pr-review-toolkit@claude-plugins-official` |  |
| `claude-extensions` | [security-guidance](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/security-guidance) | Alertas e revisão de segurança no código editado | Claude plugin `security-guidance@claude-plugins-official` |  |
| `claude-extensions` | [claude-md-management](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/claude-md-management) | Audita e melhora arquivos CLAUDE.md | Claude plugin `claude-md-management@claude-plugins-official` |  |
| `claude-extensions` | [skill-creator](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator) | Cria, melhora e avalia skills | Claude plugin `skill-creator@claude-plugins-official` |  |
| `claude-extensions` | [frontend-design](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/frontend-design) | Orientações de design de frontend/UI de nível de produção | Claude plugin `frontend-design@claude-plugins-official` |  |
| `claude-extensions` | [document-skills](https://github.com/anthropics/skills) | Skills de Excel, Word, PowerPoint e PDF | Claude plugin `document-skills@anthropic-agent-skills` |  |
| `claude-extensions` | [claude-security](https://github.com/anthropics/claude-plugins-official) | Claude Security: varredura de vulnerabilidades no código, triagem de SARIF e patches revisados por agentes | Claude plugin `claude-security@claude-plugins-official` |  |
| `claude-extensions` | [cybersecurity-skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills) | 818 skills de cibersegurança (pentest, DFIR, threat intel, cloud, malware) mapeadas para MITRE ATT&CK, NIST CSF 2.0, ATLAS, D3FEND | Claude plugin `cybersecurity-skills@anthropic-cybersecurity-skills` | Plugin grande: centenas de skills aumentam a lista que o Claude carrega a cada sessão. Desative com 'claude plugin disable cybersecurity-skills@anthropic-cybersecurity-skills' quando não precisar. |
| `claude-extensions` | [claude-red](https://github.com/SnailSploit/Claude-Red) | Claude-Red: 79 skills de segurança ofensiva (SQLi, AD, EDR evasion, exploit dev, cloud, IA ...) | Skills do repositório `SnailSploit/Claude-Red` | Não é plugin: o install.ps1 clona o repositório (git --depth 1) e copia cada pasta com SKILL.md para ~/.claude/skills/<nome>. -Update busca a versão nova e substitui as cópias. Use só em alvos autorizados. |
| `claude-extensions` | [burpsuite-project-parser](https://github.com/trailofbits/skills) | Trail of Bits: busca e extrai dados de projetos do Burp Suite (.burp) | Claude plugin `burpsuite-project-parser@trailofbits` |  |
| `claude-extensions` | [static-analysis](https://github.com/trailofbits/skills) | Trail of Bits: análise estática com CodeQL, Semgrep e SARIF | Claude plugin `static-analysis@trailofbits` |  |
| `claude-extensions` | [variant-analysis](https://github.com/trailofbits/skills) | Trail of Bits: encontra vulnerabilidades parecidas em toda a base de código | Claude plugin `variant-analysis@trailofbits` |  |
| `claude-extensions` | [insecure-defaults](https://github.com/trailofbits/skills) | Trail of Bits: detecta configurações padrão inseguras e credenciais fixas | Claude plugin `insecure-defaults@trailofbits` |  |
| `claude-extensions` | [cvss-scoring](https://github.com/trailofbits/skills) | Trail of Bits: gera vetores CVSS v4.0 a partir da descrição da vulnerabilidade | Claude plugin `cvss-scoring@trailofbits` |  |
| `claude-extensions` | [fp-check](https://github.com/trailofbits/skills) | Trail of Bits: verificação sistemática de falsos positivos | Claude plugin `fp-check@trailofbits` |  |
| `claude-extensions` | [yara-authoring](https://github.com/trailofbits/skills) | Trail of Bits: criação de regras YARA-X com lint e análise de qualidade | Claude plugin `yara-authoring@trailofbits` |  |
| `claude-tools` | [rtk](https://www.rtk-ai.app/) | RTK: reescreve comandos de shell para gastar menos tokens; hook global do Claude Code via 'rtk init -g' | Scoop `main/rtk` | O install.ps1 roda 'rtk init -g --auto-patch --no-trust-filters' (hook PreToolUse + ~/.claude/RTK.md). O rtk-proxy opcional não é configurado. Só x64. |
| `claude-tools` | [graphify](https://github.com/Graphify-Labs/graphify) | Graphify: grafo de conhecimento do código para agentes; instala sua skill no Claude Code ('graphify install') | uv tool `graphifyy` | Instalado com 'uv tool install' (pulado quando o graphify já está no PATH via pip). Gere o grafo de um projeto com /graphify . dentro do Claude Code. |
| `claude-tools` | [headroom](https://github.com/headroomlabs-ai/headroom) | Headroom: compressão de contexto; registra seu servidor MCP no Claude Code ('headroom mcp install') | uv tool `headroom-ai[mcp]` | Só o servidor MCP é configurado (--agent claude). O proxy (headroom proxy, ANTHROPIC_BASE_URL) nunca é iniciado nem definido. Confira a conexão com /mcp. |
| `claude-tools` | [ponytail](https://github.com/DietrichGebert/ponytail) | Ponytail: modo 'dev sênior preguiçoso' (YAGNI, stdlib primeiro, menor mudança que funciona) | Claude plugin `ponytail@ponytail` | O quadro de tarefas grava uma linha CSV por turno em ~/.config/ponytail/band/ (opção 'ledger'); o webhook fica desligado até você definir um com 'claude plugin configure'. |
| `claude-tools` | [context-mode](https://github.com/mksglu/context-mode) | Context Mode: execução em sandbox, busca FTS5 e continuidade de sessão para economizar contexto | Claude plugin `context-mode@context-mode` | O servidor MCP roda em Node.js (main/nodejs-lts é instalado quando falta). Diagnóstico com /ctx-doctor no Claude Code. |
| `claude-tools` | [claude-mem](https://github.com/thedotmack/claude-mem) | Claude-Mem: memória persistente entre sessões do Claude Code | Claude plugin `claude-mem@thedotmack` | Os hooks rodam em Node.js (main/nodejs-lts é instalado quando falta); Bun e uv são instalados pelo plugin na primeira execução. A memória fica em ~/.claude-mem; a telemetria anônima vem ligada ('npx claude-mem telemetry disable'). Diagnóstico com 'npx claude-mem doctor'. |
<!-- END GENERATED TOOLS TABLE -->

### Por que algumas ferramentas não são pacotes oficiais do Scoop

| Ferramenta | Decisão | Motivo |
|---|---|---|
| subfinder, httpx | Manifest próprio (`bucket/subfinder.json`, `bucket/httpx.json`) | Não existem nos buckets oficiais. Os manifests baixam os zips oficiais das releases da ProjectDiscovery, com hash dos `*_checksums.txt` publicados e `checkver`/`autoupdate` pelo GitHub. |
| John the Ripper | Manifest próprio (`bucket/john.json`) | Não existe nos buckets oficiais. Usa o build oficial da Openwall para Windows (`john-1.9.0-jumbo-1-win64.zip`). A Openwall não publica SHA256, então o manifest ainda **não tem `hash`**: o Scoop instala com um aviso. Preencha com `bin/checkhashes.ps1 -Update` do Scoop. |
| sqlmap | uv tool `sqlmap` | Não há manifest no Scoop. O sqlmap é publicado no PyPI; `uv tool` dá a ele um ambiente próprio e um Python 3.13 gerenciado, sob `~\scoop\persist\uv`. |
| Burp Suite | Scoop `nonportable/burp-suite-np` (admin) | O único manifest oficial é não portátil: roda o instalador da PortSwigger e exige elevação. Fica fora do metapackage. |
| Claude Desktop | WinGet `Anthropic.Claude` | O WinGet instala o instalador oficial assinado da Anthropic. O `extras/claude` reempacota o antigo `.nupkg` do Squirrel, e recursos que exigem a instalação oficial (Cowork) não funcionam ([ScoopInstaller/Extras#18647](https://github.com/ScoopInstaller/Extras/issues/18647)). |
| Claude-Red | Repositório de skills (`claude-skill-repo`) | Não é um plugin do Claude Code: é uma coleção de pastas `Skills/<categoria>/<skill>/SKILL.md`, copiadas uma a uma para `~/.claude/skills`. |

### Scoop vs uv vs WinGet

| | Scoop | uv | WinGet |
|---|---|---|---|
| Usado para | Quase tudo (manifests oficiais e próprios) | sqlmap, Graphify, Headroom | Claude Desktop |
| Local de instalação | `~\scoop\apps\<app>` (portátil, por usuário) | `~\scoop\persist\uv` | Instalador por usuário gerenciado pelo Windows |
| Admin | Não (exceto Burp) | Não | Não (`--scope user`) |
| Atualizar | `scoop update <app>` / `scoop update *` | `uv tool upgrade <pacote>` | `winget upgrade --id Anthropic.Claude --exact` |
| Desinstalar | `scoop uninstall <app>` | `uv tool uninstall <pacote>` | `winget uninstall --id Anthropic.Claude --exact` |
| Sem WinGet | n/a | n/a | Instalador oficial por usuário (`-NoWinGet` ou fallback automático) |
| Coberto por metapackage | Sim (menos os de admin) | Não | Não |

### Arquiteturas

Todos os pacotes têm build x64. Estes **não** têm build ARM64 e rodam emulados no Windows 11 ARM64:
`extras/zaproxy` (Java), `main/nuclei`, `main/amass`, `main/hashcat`, `extras/ghidra`, `extras/cutter`,
`scoop-security-add/httpx` e `scoop-security-add/john`. O hashcat precisa de uma GPU com driver
CUDA/OpenCL/HIP, o que limita o uso em ARM64.

### Notas por ferramenta

- **zaproxy / ghidra**: precisam de Java. O grupo `core` instala `java/temurin25-jdk` (define `JAVA_HOME`), e o
  `install.ps1` o instala antes do ZAP e do Ghidra mesmo que você escolha só `web` ou `reversing`.
- **nmap / wireshark**: precisam do Npcap para captura de pacotes (passo com admin; veja a seção acima).
- **httpx**: é o da ProjectDiscovery. Se você também tiver o `httpx` do Python, o que vem primeiro no PATH ganha.
- **nuclei**: os templates são separados do binário; rode `nuclei -update-templates`.
- **john**: o `john.pot` fica em `~\scoop\persist\john\run` e sobrevive às atualizações.
- **oh-my-posh**: adicione ao perfil (`oh-my-posh init pwsh | Invoke-Expression`) e instale uma Nerd Font
  (`oh-my-posh font install meslo`).
- **Menus de contexto / associações de arquivo** (7-Zip, Git, Windows Terminal) não são registrados
  automaticamente. Cada pacote mostra o comando `reg import ...` nas notas.

## Atualizando

```powershell
scoop update                      # atualiza o Scoop e todos os buckets (inclusive o scoop-security-add)
scoop update *                    # atualiza todos os apps do Scoop
scoop update all                  # ressincroniza um metapackage (instala ferramentas novas do grupo)
.\scripts\install.ps1 -Group all -Update   # Scoop + uv + Claude Desktop + plugins/skills de uma vez
claude plugin marketplace update trailofbits; claude plugin update <plugin>@trailofbits
```

Metapackages não têm versão upstream, então `checkver`/`autoupdate` não se aplicam a eles. A versão é
aumentada à mão quando um grupo muda. Os pacotes de que eles dependem são atualizados pelos buckets oficiais;
os manifests próprios (subfinder, httpx, john) têm `checkver`/`autoupdate`.

## Estrutura do repositório

```text
scoop-security-add/
├── bucket/                 # manifests do Scoop
│   ├── core.json  ai.json  terminal.json  web.json  recon.json  passwords.json
│   ├── reversing.json  utilities.json  claude-extensions.json  claude-tools.json  all.json   # gerados de groups.json
│   └── subfinder.json  httpx.json  john.json                                                 # manifests próprios (à mão)
├── groups.json             # fonte única de verdade: grupos, ferramentas, origens, buckets, marketplaces
├── setup.ps1               # instalador de uma linha para máquina nova
├── claude/skills/          # skills pessoais do Claude Code instaladas pelo grupo claude-extensions
├── docs/                   # post-install.md (aberto no fim do setup), claude-code-pipeline.md
├── .claude/skills/add-tool # skill do projeto: como adicionar uma ferramenta a este repositório
├── meta/metapackage.txt    # payload pequeno e fixo baixado por todo metapackage
├── scripts/
│   ├── bootstrap.ps1
│   ├── install.ps1
│   ├── status.ps1
│   ├── setup-claude.ps1    # pipeline de tokens/contexto do Claude Code (claude-tools) + relatório
│   └── lib/                # Common.ps1 (catálogo, Scoop, PATH), Tools.ps1 (instalar/detectar por origem,
│                           # incluindo repositórios de skills), Integrations.ps1 (rtk/graphify/headroom), Picker.ps1
├── tools/catalog.py        # gera + valida bucket/ e a tabela do README
├── tests/                  # testes dos scripts e auxiliares de CI
└── .github/workflows/validate.yml
```

Por que existe um arquivo de payload: o Scoop se recusa a instalar um manifest sem `url`
(*"doesn't support current architecture"*). Então cada metapackage baixa `meta/metapackage.txt`
(poucas centenas de bytes, com SHA256 fixado) do branch padrão deste repositório. Não edite esse arquivo;
se precisar, rode `python tools/catalog.py generate` para o hash ser atualizado.

## Adicionando uma ferramenta

1. Ache o nome exato do manifest nos buckets oficiais
   (`scoop search <nome>`, ou navegue em Main/Extras/Java/Nonportable no GitHub).
2. Adicione uma entrada ao grupo certo em [`groups.json`](groups.json):

   ```json
   {
       "name": "jq",
       "source": "scoop",
       "package": "main/jq",
       "command": "jq",
       "summary": "Processador de JSON na linha de comando",
       "homepage": "https://jqlang.github.io/jq/"
   }
   ```

   - `source`: `scoop` (`package` = `bucket/app`, sempre explícito), `uv-tool` (`package` = requisito do PyPI,
     mais `command` e `python` opcional), `npm` (`package` = nome npm), `winget` (`package` = id do WinGet),
     `claude-plugin` (`package` = `plugin@marketplace`), `claude-skill` (`package` = `claude/skills/<nome>`)
     ou `claude-skill-repo` (`package` = `dono/repo`, `path` opcional).
   - Sem manifest oficial? Escreva `bucket/<app>.json` (com `hash`, `checkver` e `autoupdate`) e use
     `"package": "scoop-security-add/<app>"`.
   - Manifest que exige admin (bucket `nonportable`): adicione `"admin": true`.
   - Opcional: `requirements` (aparece no README), `requires` (pacotes Scoop que precisam existir antes,
     por exemplo `["java/temurin25-jdk"]`), `integration` (passo de configuração em `scripts/lib/Integrations.ps1`).
   - Um bucket oficial novo também vai em `buckets`; um marketplace novo, em `claudeMarketplaces`.
3. Gere e valide:

   ```powershell
   python tools/catalog.py generate
   python -m pip install jsonschema
   python tools/catalog.py validate
   ```

4. Aumente `METAPACKAGE_VERSION` em `tools/catalog.py` quando as dependências de um grupo mudarem,
   para o `scoop update <grupo>` perceber.

Um grupo novo é só outra chave em `groups` (minúsculas, sem colidir com o nome de um app). Adicione também
em `all.includes`; o validador falha se o `all` não cobrir todos os grupos.

## Validação e CI

[`.github/workflows/validate.yml`](.github/workflows/validate.yml) roda em todo push e pull request, e toda semana:

- **Manifests e catálogo**: sintaxe JSON; `bucket/*.json` e este README sincronizados com `groups.json`; o
  [schema oficial do Scoop](https://github.com/ScoopInstaller/Scoop/blob/master/schema.json) (inclusive nos
  manifests próprios); todo pacote referenciado existe no seu bucket oficial; o pacote do PyPI existe; cada
  repositório de skills responde; nenhuma ferramenta ou pacote declarado duas vezes; referências
  `bucket/pacote` só para buckets declarados; sem ciclos de include; `all` cobre todos os grupos; o hash do payload confere.
- **Lint de PowerShell**: PSScriptAnalyzer.
- **Testes dos scripts**: `tests/Test-Scripts.ps1` (argumentos inválidos/válidos, códigos de saída, dry runs)
  no PowerShell 7 e no Windows PowerShell 5.1.
- **Instalações reais num runner Windows**:
  - `scoop install scoop-security-add/all` a partir de um Scoop limpo, depois uma segunda execução sem efeito e `scoop update all`.
  - `install.ps1 -Group ai,terminal,recon` (Scoop + manifests próprios + WinGet) no Windows PowerShell 5.1,
    depois uma segunda execução e `-Update`.
  - `setup.ps1` (rodado como script block, do jeito que `irm | iex` roda) com
    `-NoWinGet -Group ai,claude-extensions,claude-tools` no PowerShell 7. Confere o Claude Desktop pelo instalador
    por usuário, os plugins e as skills do Claude-Red, depois roda `status.ps1`, uma segunda execução e `-Update`.
- Os nomes dos plugins são conferidos no `marketplace.json` de cada marketplace.

Localmente:

```powershell
python tools/catalog.py check        # offline
.\tests\Test-Scripts.ps1             # nada é instalado
```

## Contribuindo

1. Faça um fork, crie um branch e edite `groups.json`. Edite os scripts só quando precisar.
2. Rode `python tools/catalog.py generate` e faça commit dos arquivos gerados.
3. Garanta que `python tools/catalog.py validate` e `.\tests\Test-Scripts.ps1` passam.
4. Abra um pull request explicando de onde vem o pacote (bucket oficial, manifest próprio, PyPI ou id do WinGet).
   Prefira um manifest oficial existente a escrever um novo.

## Créditos

Estrutura, scripts e pipeline do Claude Code baseados em
[Heitorgkk/scoop-bucket](https://github.com/Heitorgkk/scoop-bucket) (Unlicense). Skills de terceiros:
[SnailSploit/Claude-Red](https://github.com/SnailSploit/Claude-Red) (MIT),
[mukul975/Anthropic-Cybersecurity-Skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills) (Apache-2.0) e
[trailofbits/skills](https://github.com/trailofbits/skills); elas são baixadas dos repositórios originais na
instalação, não copiadas para cá.

## Licença

[Unlicense](LICENSE). As ferramentas instaladas por este bucket mantêm suas próprias licenças.
