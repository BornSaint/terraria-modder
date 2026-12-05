# Progresso do fork TerrariaModder para Terraria 1.4.6 (relatório de passagem)

Este arquivo é o ponto de partida de cada sessão que adapta o TerrariaModder (fork `BornSaint/terraria-modder` do original `Inidar1/terraria-modder`, licença MIT) para o Terraria 1.4.6. **Cada marco é feito numa sessão separada.** O fluxo está em `~/.claude/skills/WORK_TEMPLATE.md`.

## Como usar este arquivo (instruções para o próximo agente)

1. Leia este arquivo inteiro. Depois leia `CONTRIBUTING.md`, `docs/core-api-reference.md` e `docs/harmony-basics.md`.
2. O plano do M1 (build no Linux e teste de mods) foi reescrito e aprovado em 2026-12-05 (`docs/plano-m1.md`). Comece pelo bloco A1 (onde estão os assemblies `Microsoft.Xna.Framework*`) e confira se `/tmp/terraria-in` existe.
3. Implemente **só o próximo marco** da tabela abaixo, na ordem núcleo (ferramenta de diff e Core) → integração (build e deploy) → mods de exemplo.
4. Salve o plano da sessão em `docs/plano-m1.md`.
5. Ao fechar o marco, siga a seção 4 do `WORK_TEMPLATE.md` e encerre a sessão.

## Contexto e decisões do usuário (sessão de 2026-12-05)

- **Objetivo:** criar mods próprios sem depender de o autor original atualizar o TerrariaModder a cada versão do Terraria.
- **Escolha:** usar um fork do TerrariaModder adaptado, não escrever um carregador do zero (estimativa: fork em cerca de 1 sessão contra 4 a 6 sessões para um carregador compatível escrito do zero).
- **Plataforma:** só Windows, rodando no Linux pelo Proton (Steam). Não há suporte ao Terraria nativo para Linux.
- **Compatibilidade:** carregar mods feitos para o TerrariaModder (mesmo `manifest.json`, `ModBase` e `IModLifecycle`).
- **Multiplayer:** só single-player. Código de rede e de servidor dedicado (`src/Core/Net`, `src/Core/Server`) só precisa compilar e não quebrar o jogo solo.
- **Prioridade:** baixa. O usuário quer gastar poucos tokens nesta fase.
- **Sintoma atual:** no Terraria 1.4.6, F6 não abre o menu de mods. A Steam não oferece mais a 1.4.5 em "Versões do jogo e betas". A causa ainda não foi confirmada pelo log (`TerrariaInjector.log` e `TerrariaModder/core/logs/`).
- **Achado (2026-12-05):** a pasta do jogo tem a versão **nativa para Linux** (`Terraria.bin.x86_64`, `FNA.dll`, sem XNA) e não há `TerrariaInjector.log` nem `core/logs/`. Ou seja, o Proton deixou de ser forçado e o injetor nunca rodou nessa instalação: com a versão nativa, `%command%` não contém `Terraria.exe` e a opção de inicialização não troca nada. O F6 funcionava antes, via Proton. **Decisão do usuário:** voltar ao Proton forçado (não portar para FNA). O `Terraria.exe` copiado antes para `/tmp/terraria-in` é o da versão nativa e precisa ser trocado pelo da versão Windows.
- **Jogo abrindo pelo Proton (2026-12-05), sem injetor.** Três problemas resolvidos, em ordem: (1) o prefixo no NTFS (`/mnt/transition` é `fuseblk`, ntfs-3g) foi trocado por um prefixo na home do `r`; (2) faltava o driver OpenGL de 32 bits da NVIDIA (`lib32-nvidia-utils`), e o `Terraria.exe` Windows é 32 bits (`NoSuitableGraphicsDeviceException: Invalid window`); (3) o Proton 8.0 não ligava o jogo ao cliente Steam de 64 bits ("Please launch the game from your Steam client"); com o **Proton Experimental** funcionou.
- **A versão Windows da 1.4.6 usa FNA, não XNA** (o log mostra `SDL2_FNAPlatform`). O build deve referenciar o FNA, não o XNA do GAC. Na versão Windows não há `FNA.dll` solto na pasta (deve estar embutido no `Terraria.exe`; conferir no bloco D).
- **F6 abre o menu de mods com o Core 0.4.3 sem mudanças (2026-12-05).** O log de sessão não tem nenhum `ERROR` ou `WARN`: todos os patches foram aplicados (NetSync, Keybind, Events, UI, 5 sobrecargas de `SpriteBatch.Begin`, ItemProtection com arrays de 6196 para 6260). "Loaded 0 mod(s)": a pasta `mods` está vazia. O `TerrariaInjector.log` fica em `TerrariaModder/core/logs/`, não na raiz do jogo.

## Regras do projeto

- **Sem decompilação completa do jogo.** Os filtros de segurança podem bloquear isso. Use só metadados: liste tipos, métodos, campos e assinaturas por `System.Reflection` ou `Mono.Cecil` (o Cecil já vem em `core/deps`). Se precisar do corpo de um método, peça ao usuário que abra o ILSpy e cole **só aquele método**. Se algo for bloqueado, pare e avise o usuário. Não tente contornar.
- **Não versionar arquivos do jogo.** `Terraria.exe` e as DLLs do XNA nunca entram no git.
- **Valores de ajuste em dados:** nomes de métodos-alvo, IDs (ex.: `MessageID.Count`, o valor 6145 em `AssetSystem.cs`) e versões ficam em arquivo de dados quando mudarem entre versões, não fixos no código.
- **Commits:** em português, para `origin main` do fork, terminando com "(M1, bloco X)".

## Fatos do repositório (levantados em 2026-12-05)

- HEAD do fork: `7bb5d05` "chore: bump Core version to `0.4.3`". O Vault publicado está na versão 0.4.4.
- Core: `src/Core`, 125 arquivos `.cs`, `net48`. Referencia `..\..\Terraria\Terraria.exe` e o XNA por caminhos absolutos do GAC do Windows (`C:\Windows\Microsoft.NET\assembly\GAC_32\...`). No Linux, esses caminhos precisam ser sobrescritos.
- **O injetor não está no repositório.** `TerrariaInjector.exe` vem de `ConfuzzedCat/TerrariaInjector` e é distribuído com as releases. Se ele quebrar no 1.4.6, o fork precisa incluí-lo ou substituí-lo.
- Pontos com dependência explícita da 1.4.5.8: `src/Core/Server/DedServProxy.cs` (`Main.item` como `WorldItem[]`, sobrecarga de `Item.NewItem`), `src/Core/Assets/AssetSystem.cs:308` (valor 6145 fixo), `src/Core/Net/PacketIds.cs` (`MessageID.Count = 162`).
- Arquivos do Core com mais alvos de reflexão e Harmony: `Events/EventPatches.cs`, `Server/DedServProxy.cs`, `UI/UIRenderer.cs`, `Net/NetSync.cs`, `Assets/SetDefaultsPatch.cs`, `Assets/DrawPatches.cs`. O menu F6 depende de `UI/` e `Input/`.
- Mods de exemplo em `src/`: AdminPanel, AutoBuffs, BiomeSpread, DebugTools, FpsUnlocked, ItemSpawner, PetChests, QuickKeys, Randomizer, SeedLab, SkipIntro, StorageHub, WhipStacking.
- `build.bat`, `setup.bat` e `deploy.bat` só funcionam no Windows. `mod-manager/` (o Vault) é `net8.0` WinExe e fica fora do escopo.
- `docs/` é o site MkDocs do projeto (`mkdocs.yml`). Os arquivos de progresso e de plano ficam nessa pasta e podem aparecer no site se o fork publicá-lo.

## Estado dos marcos

| Marco | Estado | Sessão |
|---|---|---|
| **M1: build no Linux e teste de mods no Terraria 1.4.6 (single-player)** | próximo (plano reescrito e aprovado em [`plano-m1.md`](plano-m1.md)) | — |

## Ambiente

- Máquina: Artix Linux, usuário `t` **sem sudo**. Os comandos de root e os do usuário `r` rodam na sessão do `r`, nunca com `su - r`.
- **O jogo está em `/mnt/transition/SteamLibrary/steamapps/common/Terraria`**, sem permissão de leitura para `t`. O prefixo do Proton fica em `/home/r/proton-pfx/105600` (fora do NTFS), definido nas opções de inicialização. Proton: **Experimental**.
- **Ponte com o `r`:** o `r` copia os arquivos do jogo para `/tmp/terraria-in` (o `t` só lê). O `t` gera o build em `/tmp/terraria-out` e o `r` roda `scripts/deploy.sh --install`. Não mexer em outros diretórios pelo `socat` sem permissão explícita do usuário.
- .NET SDK 8.0.133 instalado (`/usr/bin/dotnet`). Não há `mono` nem `ilspycmd`.
- O Terraria roda pelo Proton forçado, com estas opções de inicialização na Steam para abrir o injetor:

  ```
  STEAM_COMPAT_DATA_PATH=$HOME/proton-pfx/105600 PROTON_LOG=1 bash -c 'exec "${@/Terraria.exe/TerrariaInjector.exe}"' -- %command% > $HOME/terraria-stderr.log 2>&1
  ```

  O log do Proton sai em `/home/r/steam-105600.log`.

- Testes: o repositório não tem suíte automatizada. A verificação é o build do Core e dos mods com `dotnet build`, mais o teste humano no jogo.
- Teste humano (o agente não faz): o usuário abre o jogo, aperta F6 e manda os logs.

## Decisões do M1 (respondidas em 2026-12-05)

1. **Arquivos do jogo:** o `r` copia para `/tmp/terraria-in` (comando no plano). O deploy é feito pelo `r` a partir de `/tmp/terraria-out`.
2. **Referência 1.4.5.8:** não há. O diff compara os alvos que o Core procura com o 1.4.6.
3. **Injetor:** serve como está. O `TerrariaInjector.exe` atual carrega o Core no 1.4.6 (resolvido no diagnóstico de 2026-12-05).
4. **Mods de exemplo:** só o SkipIntro precisa funcionar. Os outros só tentam compilar.
5. **Build no Linux:** `Directory.Build.props` novo na raiz, sem alterar os `.csproj` originais. O restore do NuGet pelo nuget.org está liberado.
6. **Novo escopo do M1 (2026-12-05):** como o Core carrega sem erro, os blocos A (diagnóstico), B (diff de metadados) e C (correções) saem. O M1 passa a ser **build no Linux + teste de mods**: compilar o Core e os mods no Linux, instalar o SkipIntro (e outros mods de exemplo, se compilarem) e confirmar que carregam no 1.4.6. O `plano-m1.md` precisa ser reescrito no plan mode antes de implementar.
7. **Deploy e teste (2026-12-05):** o deploy instala só os mods e mantém o Core 0.4.3 instalado (`--with-core` opcional). No teste, instalar só o SkipIntro.

## Próximo passo: M1 (build no Linux e teste de mods no Terraria 1.4.6)

O diagnóstico já foi feito fora do plano: o Core 0.4.3 carrega sem erro no 1.4.6 (ver "Achado" e "F6 abre o menu" no topo). Escopo novo, a reescrever em `plano-m1.md` no plan mode:

- **A. Build no Linux:** `Directory.Build.props` condicional que referencia `Terraria.exe`, o FNA (descobrir se está embutido no `Terraria.exe` ou se o Core precisa de outra referência para `Microsoft.Xna.Framework`) e o Harmony em `/tmp/terraria-in`. `scripts/build.sh` compila o Core e os mods.
- **B. Deploy:** `scripts/deploy.sh` copia `build/` para `/tmp/terraria-out`; `--install` (rodado pelo `r`) copia para a pasta do jogo com backup.
- **C. Teste de mods:** instalar o SkipIntro e os outros mods que compilarem; o `r` abre o jogo e manda os logs.
- **D. Fechamento:** relatório atualizado.

**Pronto quando:** no Terraria 1.4.6, abrindo pelo injetor, F6 abre o menu de mods, o SkipIntro (ou o mod escolhido) carrega e o log do Core não mostra erro de patch. Pendente de teste humano: o usuário confirma em jogo.

## Pendências

- Avaliar se `docs/progresso.md` e `docs/plano-*.md` devem sair do site MkDocs (`exclude_docs` no `mkdocs.yml`).
- Acompanhar o upstream (`Inidar1/terraria-modder`). O último push foi em 2026-11-24, o mesmo dia do lançamento do 1.4.6, então o autor pode publicar suporte oficial.
