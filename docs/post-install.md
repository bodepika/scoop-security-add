# Depois da instalação

O `setup.ps1` abre esta página quando termina. A maioria das ferramentas funciona na hora. Algumas
precisam de um passo único seu, e o checklist abaixo cobre cada uma. Pule as seções dos grupos que você
não instalou.

> **Primeiro:** feche todos os terminais e abra um novo, para o novo `PATH` valer em todo lugar.
> Confira se está tudo no lugar com:
>
> ```powershell
> & "$env:USERPROFILE\scoop\buckets\scoop-security-add\scripts\status.ps1" -Group all
> ```

## Checklist

### 1. Git (`core`)

```powershell
git config --global user.name  "Seu Nome"
git config --global user.email "voce@example.com"
git config --global init.defaultBranch main
```

### 2. Entrar no Claude (`ai`)

| Ferramenta | Como entrar |
|---|---|
| Claude Code | rode `claude` e digite `/login` |
| Claude Desktop | abra pelo menu Iniciar e faça login |

### 3. Prompt: Oh My Posh + Nerd Font (`terminal`)

```powershell
oh-my-posh font install meslo          # instala a MesloLGM Nerd Font para o seu usuário
notepad $PROFILE                        # cria o arquivo se o Notepad perguntar
```

Adicione esta linha ao perfil, salve e abra um terminal novo:

```powershell
oh-my-posh init pwsh | Invoke-Expression
```

Depois, em **Windows Terminal → Configurações → Padrões → Aparência → Fonte**, escolha `MesloLGM Nerd Font`.
Para outro visual, escolha um tema em <https://ohmyposh.dev/docs/themes> e acrescente `--config <tema ou URL>`
depois de `init pwsh`.

> Se `notepad $PROFILE` reclamar que a pasta não existe: `New-Item -ItemType File -Force $PROFILE`.

### 4. Windows Terminal (`terminal`)

- **Configurações → Inicialização → Aplicativo de terminal padrão:** Windows Terminal.
- **Configurações → Inicialização → Perfil padrão:** PowerShell (ou PowerShell 7, se usar).
- Para ter "Abrir no Terminal" no menu do botão direito do Explorer, veja as notas em `scoop info windows-terminal`.

### 5. Npcap: captura de pacotes (`recon`, precisa de admin uma vez)

O Wireshark só captura e o nmap só faz SYN scan / detecção de SO com o Npcap instalado. O instalador vem
junto dos apps; rode **um** deles uma vez (ele pede elevação):

```powershell
& "$env:USERPROFILE\scoop\apps\wireshark\current\npcap-installer.exe"
# ou
& "$env:USERPROFILE\scoop\apps\nmap\current\npcap.exe"
```

Um único Npcap serve para os dois. Ele fica fora do Scoop (em `C:\Program Files\Npcap`) e é removido pelo
Painel de Controle.

### 6. Burp Suite (`web`, precisa de admin)

O manifest `nonportable/burp-suite-np` só instala num PowerShell **como administrador**:

```powershell
scoop install nonportable/burp-suite-np
```

Num shell normal o `install.ps1` mostra `needs admin` para o Burp e segue com o resto. Sem licença ele abre
como Community Edition.

### 7. Certificados de proxy (`web`)

ZAP, Burp e mitmproxy escutam em `127.0.0.1:8080` por padrão; rode um de cada vez ou mude a porta de um deles.
Para ver tráfego HTTPS, importe o certificado CA do proxy **no navegador que você usa para testar** (de
preferência um perfil separado do Firefox), nunca no repositório de máquina do Windows:

| Proxy | Onde pegar o certificado |
|---|---|
| ZAP | Ferramentas → Opções → Rede → Certificados do servidor → Salvar |
| Burp | com o proxy ativo, abra `http://burp` → CA Certificate |
| mitmproxy | com o proxy ativo, abra `http://mitm.it` |

Remova o certificado quando não precisar mais dele.

### 8. Templates e dados das ferramentas (`web`, `recon`)

```powershell
nuclei -update-templates       # baixa/atualiza os templates do nuclei
```

- **subfinder / amass:** chaves de API opcionais melhoram os resultados
  (`%USERPROFILE%\.config\subfinder\provider-config.yaml`).
- **Wordlists** não são instaladas. Se quiser a SecLists (~1 GB), guarde em `~\wordlists`.
- **httpx:** este é o da ProjectDiscovery. Se você também tem o `httpx` do Python, confira com
  `Get-Command httpx -All` qual vem primeiro no PATH.

### 9. Java, Ghidra e ZAP (`core`, `reversing`, `web`)

- O Scoop define `JAVA_HOME` para o Temurin JDK 25. Confira com `java -version`.
- Abra o Ghidra com `ghidraRun` (ou pelo menu Iniciar) e o ZAP com `zap`.

### 10. hashcat (`passwords`)

O hashcat usa a GPU: mantenha o driver da placa de vídeo atualizado e confira com `hashcat -I`.
O arquivo `john.pot` do John fica em `~\scoop\persist\john\run`, então sobrevive às atualizações.

### 11. Sysinternals (`reversing`)

Na primeira execução cada ferramenta pede para aceitar o EULA. Procmon e alguns outros pedem elevação ao abrir.

### 12. Extras do Claude Code (`claude-extensions`, `claude-tools`)

- Dentro do `claude`: `/plugin` lista os plugins e `/mcp` mostra os servidores MCP (headroom, context-mode).
- As skills do Claude-Red ficam em `~\.claude\skills\offensive-*`; o clone fica em
  `%LOCALAPPDATA%\scoop-security-add\skill-repos`.
- O plugin `cybersecurity-skills` tem 818 skills. Se a lista de skills pesar nas sessões, desative quando não precisar:
  `claude plugin disable cybersecurity-skills@anthropic-cybersecurity-skills`.
- `rtk gain` mostra quantos tokens o RTK economizou; `/graphify .` gera o grafo de um projeto.

## Manter tudo atualizado

```powershell
scoop update; scoop update *                          # todos os apps do Scoop
& "$env:USERPROFILE\scoop\buckets\scoop-security-add\scripts\install.ps1" -Group all -Update   # uv, plugins, skills e Claude Desktop também
scoop cleanup *                                       # apaga versões antigas
```

Ferramentas novas adicionadas a um grupo chegam com `scoop update <grupo>`, por exemplo `scoop update all`.

## Outras dicas

- **Faltou alguma coisa?** Rode de novo o mesmo comando `irm ... | iex`. O que já está instalado é pulado.
- **Procurar um app:** `scoop search <nome>`. Instale avulsos com `scoop install extras/<nome>`.
- **Recriar os atalhos de um app:** `scoop reset <app>`.

## O que foi instalado

<!-- BEGIN GENERATED TOOLS LIST (tools/catalog.py generate) -->

### Base (`core`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [git](https://gitforwindows.org/) | Git for Windows (portátil); o Claude Code usa o Git Bash | Scoop `main/git` |
| [7zip](https://www.7-zip.org/) | Compactador de arquivos (wordlists, amostras, dumps) | Scoop `main/7zip` |
| [uv](https://docs.astral.sh/uv/) | Gerenciador de pacotes e ferramentas Python (instala o sqlmap, Graphify e Headroom) | Scoop `main/uv` |
| [jdk](https://adoptium.net/) | Eclipse Temurin JDK 25 (define JAVA_HOME); exigido pelo Ghidra e pelo ZAP | Scoop `java/temurin25-jdk` |

### Claude (`ai`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [claude-code](https://code.claude.com/) | Claude Code CLI (binário nativo oficial da Anthropic) | Scoop `main/claude-code` |
| [claude-gui](https://claude.com/download) | Claude Desktop, instalador oficial da Anthropic | WinGet `Anthropic.Claude` ou instalador oficial por usuário |

### Terminal (`terminal`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [windows-terminal](https://github.com/microsoft/terminal) | Windows Terminal (portátil) | Scoop `extras/windows-terminal` |
| [oh-my-posh](https://ohmyposh.dev/) | Motor de temas para o prompt | Scoop `main/oh-my-posh` |

### Web e Proxy (`web`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [zaproxy](https://www.zaproxy.org/) | OWASP ZAP: proxy de interceptação e scanner de aplicações web | Scoop `extras/zaproxy` |
| [burp-suite](https://portswigger.net/burp/communitydownload) | Burp Suite (Community sem licença; Pro com licença) | Scoop `nonportable/burp-suite-np` (admin) |
| [mitmproxy](https://mitmproxy.org/) | Proxy HTTPS interativo de linha de comando (mitmproxy, mitmdump, mitmweb) | Scoop `extras/mitmproxy` |
| [sqlmap](https://sqlmap.org/) | Detecção e exploração automática de SQL injection | uv tool `sqlmap` |
| [ffuf](https://github.com/ffuf/ffuf) | Fuzzer web rápido (diretórios, parâmetros, vhosts) | Scoop `main/ffuf` |
| [gobuster](https://github.com/OJ/gobuster) | Força bruta de URIs, subdomínios DNS e virtual hosts | Scoop `main/gobuster` |
| [nuclei](https://docs.projectdiscovery.io/tools/nuclei) | Scanner de vulnerabilidades baseado em templates YAML | Scoop `main/nuclei` |

### Rede e Reconhecimento (`recon`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [nmap](https://nmap.org/) | Scanner de portas e serviços | Scoop `main/nmap` |
| [wireshark](https://www.wireshark.org/) | Análise de tráfego de rede | Scoop `extras/wireshark` |
| [subfinder](https://github.com/projectdiscovery/subfinder) | Descoberta passiva de subdomínios (ProjectDiscovery) | Scoop `scoop-security-add/subfinder` |
| [httpx](https://github.com/projectdiscovery/httpx) | Sondagem HTTP rápida de hosts (status, título, tecnologias) da ProjectDiscovery | Scoop `scoop-security-add/httpx` |
| [amass](https://owasp.org/www-project-amass/) | OWASP Amass: mapeamento de superfície de ataque e descoberta de ativos | Scoop `main/amass` |

### Senhas e Hashes (`passwords`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [hashcat](https://hashcat.net/hashcat/) | Recuperação de senhas acelerada por GPU | Scoop `main/hashcat` |
| [john](https://www.openwall.com/john/) | John the Ripper 1.9.0-jumbo-1 (build oficial da Openwall para Windows) | Scoop `scoop-security-add/john` |

### Engenharia Reversa (`reversing`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [ghidra](https://ghidra-sre.org/) | Framework de engenharia reversa da NSA (disassembler + decompilador) | Scoop `extras/ghidra` |
| [x64dbg](https://x64dbg.com/) | Debugger x64/x32 para Windows | Scoop `extras/x64dbg` |
| [radare2](https://www.radare.org/n/radare2.html) | Framework de engenharia reversa de linha de comando | Scoop `main/radare2` |
| [cutter](https://cutter.re/) | Interface gráfica (Qt) para o Rizin | Scoop `extras/cutter` |
| [hxd](https://mh-nexus.de/en/hxd/) | Editor hexadecimal e de disco | Scoop `extras/hxd` |
| [dnspyex](https://github.com/dnSpyEx/dnSpy) | Debugger e editor de assemblies .NET (continuação do dnSpy) | Scoop `extras/dnspyex` |
| [sysinternals](https://learn.microsoft.com/sysinternals/) | Sysinternals Suite: Process Explorer, Procmon, Autoruns, Sigcheck e outros | Scoop `extras/sysinternals` |

### Utilidades (`utilities`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [cyberchef](https://gchq.github.io/CyberChef/) | Encode, decode, cripto e análise de dados rápida (offline) | Scoop `extras/cyberchef` |
| [keepassxc](https://keepassxc.org/) | Cofre de senhas offline | Scoop `extras/keepassxc` |
| [putty](https://www.chiark.greenend.org.uk/~sgtatham/putty/) | Cliente SSH/Telnet/serial (putty, plink, pscp, puttygen) | Scoop `extras/putty` |
| [winscp](https://winscp.net/) | Transferência de arquivos SFTP/SCP/FTP/WebDAV/S3 | Scoop `extras/winscp` |

### Plugins e Skills do Claude Code (`claude-extensions`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [commit-commands](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/commit-commands) | Slash commands para commit, push e PR | Claude plugin `commit-commands@claude-plugins-official` |
| [feature-dev](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/feature-dev) | Desenvolvimento guiado de features com agentes explorer/architect/reviewer | Claude plugin `feature-dev@claude-plugins-official` |
| [code-review](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/code-review) | Revisão de pull requests com vários agentes | Claude plugin `code-review@claude-plugins-official` |
| [pr-review-toolkit](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/pr-review-toolkit) | Agentes especializados de revisão de PR (testes, erros, tipos, comentários) | Claude plugin `pr-review-toolkit@claude-plugins-official` |
| [security-guidance](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/security-guidance) | Alertas e revisão de segurança no código editado | Claude plugin `security-guidance@claude-plugins-official` |
| [claude-md-management](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/claude-md-management) | Audita e melhora arquivos CLAUDE.md | Claude plugin `claude-md-management@claude-plugins-official` |
| [skill-creator](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator) | Cria, melhora e avalia skills | Claude plugin `skill-creator@claude-plugins-official` |
| [frontend-design](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/frontend-design) | Orientações de design de frontend/UI de nível de produção | Claude plugin `frontend-design@claude-plugins-official` |
| [document-skills](https://github.com/anthropics/skills) | Skills de Excel, Word, PowerPoint e PDF | Claude plugin `document-skills@anthropic-agent-skills` |
| [claude-security](https://github.com/anthropics/claude-plugins-official) | Claude Security: varredura de vulnerabilidades no código, triagem de SARIF e patches revisados por agentes | Claude plugin `claude-security@claude-plugins-official` |
| [cybersecurity-skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills) | 818 skills de cibersegurança (pentest, DFIR, threat intel, cloud, malware) mapeadas para MITRE ATT&CK, NIST CSF 2.0, ATLAS, D3FEND | Claude plugin `cybersecurity-skills@anthropic-cybersecurity-skills` |
| [claude-red](https://github.com/SnailSploit/Claude-Red) | Claude-Red: 79 skills de segurança ofensiva (SQLi, AD, EDR evasion, exploit dev, cloud, IA ...) | Skills do repositório `SnailSploit/Claude-Red` |
| [burpsuite-project-parser](https://github.com/trailofbits/skills) | Trail of Bits: busca e extrai dados de projetos do Burp Suite (.burp) | Claude plugin `burpsuite-project-parser@trailofbits` |
| [static-analysis](https://github.com/trailofbits/skills) | Trail of Bits: análise estática com CodeQL, Semgrep e SARIF | Claude plugin `static-analysis@trailofbits` |
| [variant-analysis](https://github.com/trailofbits/skills) | Trail of Bits: encontra vulnerabilidades parecidas em toda a base de código | Claude plugin `variant-analysis@trailofbits` |
| [insecure-defaults](https://github.com/trailofbits/skills) | Trail of Bits: detecta configurações padrão inseguras e credenciais fixas | Claude plugin `insecure-defaults@trailofbits` |
| [cvss-scoring](https://github.com/trailofbits/skills) | Trail of Bits: gera vetores CVSS v4.0 a partir da descrição da vulnerabilidade | Claude plugin `cvss-scoring@trailofbits` |
| [fp-check](https://github.com/trailofbits/skills) | Trail of Bits: verificação sistemática de falsos positivos | Claude plugin `fp-check@trailofbits` |
| [yara-authoring](https://github.com/trailofbits/skills) | Trail of Bits: criação de regras YARA-X com lint e análise de qualidade | Claude plugin `yara-authoring@trailofbits` |

### Ferramentas de Token e Contexto do Claude Code (`claude-tools`)

| Ferramenta | O que faz | Origem |
|---|---|---|
| [rtk](https://www.rtk-ai.app/) | RTK: reescreve comandos de shell para gastar menos tokens; hook global do Claude Code via 'rtk init -g' | Scoop `main/rtk` |
| [graphify](https://github.com/Graphify-Labs/graphify) | Graphify: grafo de conhecimento do código para agentes; instala sua skill no Claude Code ('graphify install') | uv tool `graphifyy` |
| [headroom](https://github.com/headroomlabs-ai/headroom) | Headroom: compressão de contexto; registra seu servidor MCP no Claude Code ('headroom mcp install') | uv tool `headroom-ai[mcp]` |
| [ponytail](https://github.com/DietrichGebert/ponytail) | Ponytail: modo 'dev sênior preguiçoso' (YAGNI, stdlib primeiro, menor mudança que funciona) | Claude plugin `ponytail@ponytail` |
| [context-mode](https://github.com/mksglu/context-mode) | Context Mode: execução em sandbox, busca FTS5 e continuidade de sessão para economizar contexto | Claude plugin `context-mode@context-mode` |
| [claude-mem](https://github.com/thedotmack/claude-mem) | Claude-Mem: memória persistente entre sessões do Claude Code | Claude plugin `claude-mem@thedotmack` |

<!-- END GENERATED TOOLS LIST -->
