# Progresso do fork TerrariaModder para Terraria 1.4.6 (relatório de passagem)

Este arquivo é o ponto de partida de cada sessão que adapta o TerrariaModder (fork `BornSaint/terraria-modder` do original `Inidar1/terraria-modder`, licença MIT) para o Terraria 1.4.6. **Cada marco é feito numa sessão separada.** O fluxo está em `~/.claude/skills/WORK_TEMPLATE.md`.

## Como usar este arquivo (instruções para o próximo agente)

1. Leia este arquivo inteiro. Depois leia `CONTRIBUTING.md`, `docs/core-api-reference.md` e `docs/harmony-basics.md`.
2. O M1 e o M2 estão feitos (2026-12-05). O próximo marco ainda não foi definido: pergunte ao usuário.
3. Implemente **só o próximo marco** da tabela abaixo, na ordem núcleo (ferramenta de diff e Core) → integração (build e deploy) → mods de exemplo.
4. Salve o plano da sessão em `docs/plano-mN.md`.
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

- **Decompilar à vontade, por classe ou método (decisão do usuário, 2026-12-05).** Use o `ilspycmd` (ILSpy de linha de comando) no `Terraria.exe`: `ilspycmd -t <Tipo> /tmp/terraria-in/Terraria.exe -r /tmp/terraria-in/xna -o <pasta>`. Está instalado como ferramenta global em `~/.dotnet/tools/ilspycmd`. Para reinstalar: `dotnet tool install -g ilspycmd --version 9.1.0.7988`. Não há ganho prático em decompilar o jogo inteiro de uma vez, então decompile só o que o mod precisa.
  - **Motivo (uso legítimo):** uma busca na web em 2026-12-05 mostrou que a Re-Logic apoia mods oficialmente. Ela levou o tModLoader para a Steam como DLC gratuita, junto com o Journey's End, e disse que estava "passando as chaves para os fãs" ([PC Gamer](https://www.pcgamer.com/terraria-mod-loader-steam-tmodloader), [GamingOnLinux](https://www.gamingonlinux.com/2020/04/modding-terraria-on-steam-is-about-to-get-easier-with-tmodloader-and-later-steam-workshop-for-it)). O próprio tModLoader é feito a partir do código decompilado do jogo, segundo o guia de contribuição dele ([GitHub](https://github.com/tModLoader/tModLoader)). Nenhuma declaração da Re-Logic sobre decompilação foi encontrada, nem a favor nem contra. Decompilar aqui serve só para escrever patches de interoperabilidade numa cópia própria do jogo.
  - **Teste:** a classe `Terraria.Chest` (3699 linhas) foi decompilada e lida sem bloqueio.
  - **Fora do git:** o código decompilado é da Re-Logic. Ele fica em `/tmp` ou numa pasta fora do repositório e nunca entra em commit (seria redistribuição).
  - Se algo for bloqueado, pare e avise o usuário. Não tente contornar; a regra será revista.
- **Não versionar arquivos do jogo.** `Terraria.exe` e as DLLs do XNA nunca entram no git.
- **Valores de ajuste em dados:** nomes de métodos-alvo, IDs (ex.: `MessageID.Count`, o valor 6145 em `AssetSystem.cs`) e versões ficam em arquivo de dados quando mudarem entre versões, não fixos no código.
- **Commits:** em português, para `origin main` do fork, terminando com "(MN, bloco X)".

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
| M1: build no Linux e teste de mods no Terraria 1.4.6 (single-player) | **feito** (2026-12-05, [`plano-m1.md`](plano-m1.md)) | 2026-12-05 |
| M2: mod OldManSpawn (jogador começa ao lado do Old Man) | **feito** (2026-12-05, [`plano-m2.md`](plano-m2.md)) | 2026-12-05 |
| **M3: a definir** | próximo | — |

## Ambiente

- Máquina: Artix Linux, usuário `t` **sem sudo**. Os comandos de root e os do usuário `r` rodam na sessão do `r`, nunca com `su - r`.
- **O jogo está em `/mnt/transition/SteamLibrary/steamapps/common/Terraria`**, sem permissão de leitura para `t`. O prefixo do Proton fica em `/home/r/proton-pfx/105600` (fora do NTFS), definido nas opções de inicialização. Proton: **Experimental**.
- **Ponte com o `r`:** o `r` copia os arquivos do jogo para `/tmp/terraria-in` (o `t` só lê). O `t` gera o build em `/tmp/terraria-out` e o `r` roda `scripts/deploy.sh --install`. Não mexer em outros diretórios pelo `socat` sem permissão explícita do usuário.
- .NET SDK 8.0.133 instalado (`/usr/bin/dotnet`). Não há `mono`. O `ilspycmd` é instalado por `dotnet tool` (ver Regras do projeto).
- O Terraria roda pelo Proton forçado, com estas opções de inicialização na Steam para abrir o injetor:

  ```
  STEAM_COMPAT_DATA_PATH=$HOME/proton-pfx/105600 PROTON_LOG=1 bash -c 'exec "${@/Terraria.exe/TerrariaInjector.exe}"' -- %command% > $HOME/terraria-stderr.log 2>&1
  ```

  O log do Proton sai em `/home/r/steam-105600.log`.

- Testes: o repositório não tem suíte automatizada. A verificação é o build (cerca de 1 min) mais o teste humano no jogo:

  ```bash
  scripts/build.sh                       # Core + 14 mods; sai com 1 só se o Core ou o SkipIntro falharem
  scripts/deploy.sh --mods skip-intro,old-man-spawn   # ids separados por vírgula; gera /tmp/terraria-out (sem --mods: todos)
  /tmp/terraria-out/deploy.sh --install  # como r; --with-core instala também o Core
  ```

- **Entrada do build (`/tmp/terraria-in`):** `Terraria.exe` e `0Harmony.dll` do jogo; em `xna/`, os encaminhadores `Microsoft.Xna.Framework{,.Graphics,.Game}.dll` e o `WineMono.FNA.dll` do wine-mono do Proton Experimental (`<SteamLibrary>/steamapps/common/Proton - Experimental/files/share/wine/mono/wine-mono-11.3.0/lib/mono/gac/`). `/tmp` é limpo no boot: o comando de cópia está no plano do M1 e na seção do M1 abaixo. Outra pasta: `TERRARIA_DIR=/caminho scripts/build.sh`.
- **Ponte com o `r` (desde 2026-12-05, mantida para o M2):** socket `/tmp/r-bridge/sock` (pasta 700 com ACL só para `t`), aberto pelo `r` com `socat UNIX-LISTEN:/tmp/r-bridge/sock,fork,mode=666 EXEC:'bash -s',stderr`. Uso pelo `t`: `printf '%s\n' "<comando>" | socat -t 600 - UNIX-CONNECT:/tmp/r-bridge/sock`. Só para os comandos do plano; nunca sudo. Se não estiver no ar, pedir ao usuário que o `r` abra.
- Teste humano (o agente não faz): o usuário abre o jogo, aperta F6 e manda os logs.
- **Core instalado no jogo (desde 2026-12-05):** o Core compilado deste fork, não mais o 0.4.3 da release. Instale com `--with-core` quando o Core mudar; o original está em `TerrariaModder.bak-20261205-182847/`.

## Decisões do M1 (respondidas em 2026-12-05)

1. **Arquivos do jogo:** o `r` copia para `/tmp/terraria-in` (comando no plano). O deploy é feito pelo `r` a partir de `/tmp/terraria-out`.
2. **Referência 1.4.5.8:** não há. O diff compara os alvos que o Core procura com o 1.4.6.
3. **Injetor:** serve como está. O `TerrariaInjector.exe` atual carrega o Core no 1.4.6 (resolvido no diagnóstico de 2026-12-05).
4. **Mods de exemplo:** só o SkipIntro precisa funcionar. Os outros só tentam compilar.
5. **Build no Linux:** `Directory.Build.props` novo na raiz, sem alterar os `.csproj` originais. O restore do NuGet pelo nuget.org está liberado.
6. **Novo escopo do M1 (2026-12-05):** como o Core carrega sem erro, os blocos A (diagnóstico), B (diff de metadados) e C (correções) saem. O M1 passa a ser **build no Linux + teste de mods**: compilar o Core e os mods no Linux, instalar o SkipIntro (e outros mods de exemplo, se compilarem) e confirmar que carregam no 1.4.6. O `plano-m1.md` precisa ser reescrito no plan mode antes de implementar.
7. **Deploy e teste (2026-12-05):** o deploy instala só os mods e mantém o Core 0.4.3 instalado (`--with-core` opcional). No teste, instalar só o SkipIntro.

## M1: build no Linux e teste de mods no Terraria 1.4.6

Plano em [`plano-m1.md`](plano-m1.md). Commits `029ce5b` (A), `6da28dd` (B) e o deste relatório (D). O bloco C (teste) não gerou arquivos. Subagents: crítico cego (skill `critico-cego`, Claude Sonnet 5.5) em 3 rodadas no bloco A e 2 no B.

- **A. Build no Linux:** `Directory.Build.props` (só fora do Windows) troca os `HintPath` de `Terraria`, `0Harmony` e `Microsoft.Xna.Framework*` por `TerrariaDir` (padrão `/tmp/terraria-in`), adiciona o `WineMono.FNA` e o pacote `Microsoft.NETFramework.ReferenceAssemblies`, e não copia DLLs do jogo nem o Harmony para `build/plugins`. `tools/FnaRefRewriter` (Cecil, só metadados) roda depois de cada build e troca a referência `WineMono.FNA` pelas `Microsoft.Xna.Framework*` 4.0.0.0 que o `Terraria.exe` usa. `scripts/build.sh` espelha o `build.bat`. Resultado: Core + **13 de 13 mods** compilam, 0 erros. **Contra o golden:** não há golden.
- **B. Deploy:** `scripts/deploy.sh` gera `/tmp/terraria-out` no layout do `deploy.bat` (`--mods` limita os ids) e copia a si mesmo para lá. `/tmp/terraria-out/deploy.sh --install` (como `r`) instala só os mods; `--with-core` também o Core. O que for sobrescrito vai para `TerrariaModder.bak-<data>/`; arquivos iguais são pulados; `config.json`/`config.ini` existentes nunca são sobrescritos.
- **C. Teste de mods:** SkipIntro instalado pela ponte (nada sobrescrito, Core 0.4.3 mantido). No jogo, F6 mostra o SkipIntro. Log do Core: `Loaded 1 mod(s), 0 dependency error(s), 0 load error(s)`, `Successfully patched Main.DoUpdate`, `Intro splash skipped!`, 0 linhas `ERROR`/`WARN`.

### Desvios e decisões

| Plano ou pedido | Implementado | Motivo |
|---|---|---|
| A1: FNA embutido no `Terraria.exe` ou solto na pasta do jogo | Nenhum dos dois: o `Terraria.exe` referencia `Microsoft.Xna.Framework*` e, no Proton, eles vêm do GAC do wine-mono (encaminhadores para `WineMono.FNA`) | Achado por Cecil; o usuário escolheu procurar no prefixo/Proton |
| Build referencia o XNA/FNA direto | Pós-build com `tools/FnaRefRewriter` | O compilador gravava `WineMono.FNA 26.8`; uma atualização do Proton quebraria os mods. Decisão do usuário |
| O `r` roda os comandos na sessão dele | Ponte socket `/tmp/r-bridge` (comandos do `r` rodados pelo agente) | Pedido do usuário; instalação confirmada antes |
| — | Opção `--mods` no `deploy.sh` e cópia do script para `/tmp/terraria-out` | Instalar só o SkipIntro e permitir ao `r` rodar o `--install` |

### Verificação feita

- Sem suíte automatizada. `scripts/build.sh`: Core + 13/13 mods OK; códigos de saída conferidos com Core quebrado (1, aborta), SkipIntro quebrado (1), mod comum quebrado (0) e jogo ausente (1).
- Todos os DLLs gerados: `I386`, `Net_4_0`, `Terraria 1.4.6.2`, XNA `4.0.0.0`/`842cf8be1de50553`, nenhuma referência a `WineMono.FNA`.
- `deploy.sh` testado contra uma pasta de jogo falsa: só mods, `--with-core`, backup, reinstalação sem mudanças, config preservada, erros.
- Crítico cego (Claude Sonnet 5.5): A em 3 rodadas (corrigidos: Harmony em `build/plugins`, mensagem sem causa quando falta o jogo, idioma misto); B em 2 rodadas (corrigidos: `--install` criava `core/config.ini` sem `--with-core`, falta do próximo passo e dos ids válidos nas mensagens).
- **Menores restantes:** resumo do build conta o SkipIntro entre os 13 mods; a falha de um mod comum não tem aviso no fim; "desfazer" do `--install` não apaga arquivos novos; `--help` cita o caminho do jogo desta máquina.
- **Observação do teste humano:** a logo da Re-Logic ainda aparece. O SkipIntro só corta a animação quando o carregamento termina (13 s depois do patch neste teste); é o comportamento do mod original. Aceito pelo usuário.

## M2: mod OldManSpawn

Plano em [`plano-m2.md`](plano-m2.md). Commits `542660c` (A) e o deste relatório (C). O bloco B (build, deploy e teste) não gerou arquivos. Subagents: worker-hydrogen no **gemini-4-neon-medium via agy** para implementar o mod e corrigir o README; crítico cego (skill `critico-cego`, **gemini-4-neon-medium via agy**) em 2 rodadas no bloco A.

- **A. Mod:** `src/OldManSpawn/{OldManSpawn.csproj, manifest.json, Mod.cs, README.md}`. Config `OldManSpawnConfig` em `Mod.cs`: `Enabled` (padrão `true`) e `DistanceTiles` (`Range(1, 10)`, padrão 2). `GameEvents.OnWorldLoad` arma o teleporte; `OnWorldUnload`/`OnReturnToMenu` desarmam; o teleporte roda em `FrameEvents.OnPostUpdate` só em single-player. Alvo: Old Man (`NPCID.OldMan`); fallback: entrada da Dungeon; sem Dungeon, só loga. **Contra o golden:** não há golden.
- **B. Build, deploy e teste:** build com Core + **14 de 14 mods**, 0 erros e 0 avisos no `OldManSpawn.log`. Deploy de `skip-intro,old-man-spawn` e `--install` pela ponte (Core 0.4.3 mantido). Log do Core: `Loaded 2 mod(s), 0 dependency error(s), 0 load error(s)`, `[old-man-spawn] Teleported next to Old Man at (701, 231)`, `Config changed: Enabled=False`, 0 linhas `ERROR`/`WARN`.

### Desvios e decisões

| Plano ou pedido | Implementado | Motivo |
|---|---|---|
| Log `[old-man-spawn] Teleported ...` | A mensagem não repete o prefixo | O `ModLogger` do Core já prefixa `[old-man-spawn]` |
| `scripts/deploy.sh --mods skip-intro old-man-spawn` | `--mods skip-intro,old-man-spawn` | O script só aceita ids separados por vírgula |
| Subagent padrão do worker-hydrogen (hydrogen-high) | gemini-4-neon-medium | Pedido do usuário |

### Verificação feita

- Sem suíte automatizada. `scripts/build.sh`: Core + 14/14 mods OK.
- Teste humano (usuário, 2026-12-05): (1) ao entrar no mundo, apareceu ao lado do Old Man; (2) ao morrer, renasceu no spawn normal (ao lado do Guia); (3) com o mod desligado no F6, reentrou no spawn normal. O item (4), mundo com Skeletron derrotado, não foi testado.
- Crítico cego (gemini-4-neon-medium): A em 2 rodadas (corrigido: o README não dizia que, sem Dungeon, o mod não faz nada).
- **Menores restantes:** `DistanceTiles` sempre põe o jogador à direita do Old Man, sem conferir se ali há bloco sólido.
- **Pendente:** ~~teste (4), fallback da Dungeon~~ feito em 2026-12-05 (ver "Pendências resolvidas").

## Teste dos 12 mods de exemplo (fora de marco, 2026-12-05)

Pedido do usuário. Decisões: carga pelo log + uso básico pelo usuário, mundo e personagem novos de teste, instalação em 3 lotes, mods ficam instalados. Sem subagents.

- **Lote 1 (QoL):** auto-buffs, quick-keys, pet-chests, storage-hub, whip-stacking, fps-unlocked. Testados pelo usuário: régua (K), quick stack (End), StorageHub (F5), FpsUnlocked em *Capped* 144, buff da Crystal Ball, PetChests (porquinho pelo pet), tocha automática. WhipStacking só pelo log (patch aplicado).
- **Lote 2 (mundo/cheat):** admin-panel, item-spawner, biome-spread, randomizer, seed-lab. Testados: AdminPanel (painel, hora, teleporte Hell, god mode F9), ItemSpawner, painéis do Randomizer (Numpad /) e do SeedLab (F10). BiomeSpread só pelo log (`World loaded - spread DISABLED`).
- **Lote 3:** debug-tools. Console (Ctrl + tecla "Tilde") com `help`; API em `localhost:7878` respondeu `status`, `mods` (14 Loaded), `health` (0 erros), `player`, `world`, `diagnostics`.
- Log do Core: `Loaded 13 mod(s), 0 dependency error(s), 0 load error(s)` (14 com o debug-tools), 0 `ERROR`; único `WARN` é o StorageHub criando config de mundo novo.
- **Correção no ItemSpawner** (commit `e739761`): o catálogo guardava os nomes no idioma em que foi montado. Agora a busca aceita também o nome em inglês (lido de `Terraria.Localization.Content.en-US.Items.json`, embutido no `Terraria.exe`) e o catálogo é refeito quando `Language.ActiveCulture` muda. Confirmado pelo usuário nos dois idiomas. `ItemID.Search` não compila nos mods (`IdDictionary` fica no ReLogic); usado `ContentSamples.ItemPersistentIdsByNetIds`.
- **Testes pela API do DebugTools** (pedido do usuário; sem screenshots, conferência visual pelo usuário):
  - WhipStacking: `Main.player[0].maxTagEffects` = 5 ligado, 1 desligado (valor vanilla do 1.4.6, confirmado no `Player` decompilado).
  - BiomeSpread: `WorldGen.AllowedToSpreadInfections` = `false` com o mod ligado; `true` ao desligar.
  - SeedLab: `seed-lab.toggle endless_halloween` liga e desliga `Main.forceHalloweenForever`. **Defeito do mod original:** `seed-lab.reset` não reverte, porque `InitFromWorldFlags` lê as flags já alteradas pelo SeedLab como originais do mundo e depois recarrega o estado salvo. Corrigido depois (ver "Pendências resolvidas").
  - Randomizer: `ModuleRecipes` embaralha 3603/3603 resultados de receita; desligar restaura os originais.
  - StorageHub: 3 baús registrados ao abrir (2 colocados pela API, o Mysterious Chest pelo usuário). Mysterious Chest com 40 espaços (tier 0). O clique virtual da API não colocou o item (local ocupado por um bloco, segundo o usuário).
- **Atalhos no teclado ABNT2:** o 1.4.6 (FNA) lê as teclas pela posição do teclado americano. "Tilde" é a tecla `'` do ABNT2; o `\` padrão do AdminPanel não corresponde ao `\` do ABNT2. Basta refazer o atalho no F6. Sem mudança de código.

## Pendências resolvidas (fora de marco, 2026-12-05)

Pedido do usuário: resolver as pendências. Sem subagents, sem crítico cego (fora do plan mode).

- **SeedLab `seed-lab.reset`:** `CmdReset` agora chama `Reset()` (restaura as flags originais) e `InitFromWorldFlags(loadSavedState: false)` antes do `SaveState()`. Teste pela API: Endless Christmas (o mundo não tem) ligado e resetado volta a desligado. Os 15 seeds ligados juntos rodaram 30 s sem `ERROR`/`WARN`; o reset devolveu todos ao estado do mundo.
  - **Efeito do defeito antigo:** o mundo de teste `mod_world_test2` ficou com `forceHalloweenForever` gravado no arquivo (o reset antigo capturou a flag como original e a proteção de salvamento a gravou). Decisão do usuário: deixar assim.
- **MkDocs:** `exclude_docs` no `mkdocs.yml` tira `progresso.md` e `plano-*.md` do site. Não testado (sem `mkdocs` instalado).
- **Nome das teclas no F6:** `KeyCode.GetDisplayName` e `KeyCombo.ToDisplayString` chamam `Keyboard.GetKeyFromScancodeEXT` do FNA por reflexão (sem ela, XNA, nada muda) e mostram a tecla do layout real. Usado só na tela do F6 (`ModMenu.cs`); o arquivo de atalhos continua com `ToString()`/`GetName`. Confirmado pelo usuário: o console aparece como `Ctrl+'` no ABNT2.
- **Core do fork instalado (decisão do usuário):** `deploy.sh --install --with-core`. O Core 0.4.3 original está em `TerrariaModder.bak-20261205-182847/`.
- **OldManSpawn, fallback da Dungeon:** Old Man morto pela API (`/api/npcs/kill`, tipo 37), saída e entrada no mundo pela API. Log: `Teleported to Dungeon entrance at (3451, 272)`; posição do jogador confere. O mod estava com `Enabled: false` desde o teste (3) do M2; o usuário religou no F6.
- **Randomizer:** o usuário ligou os módulos pelo painel. Log sem `ERROR`/`WARN`, patches aplicados em Enemy Drops, Recipes, Shops, Fishing, Tile Drops, Spawns, Item Stats, Gravity (multiplicador alterado) e Weather. No jogo: Necromancer na porta da Dungeon e Pixies no spawn (Spawn Shuffle). Chest Loot e Starting Items só agem na criação de mundo (`IsWorldGen`) e não foram testados.
- **Upstream:** sem mudanças; HEAD `7bb5d05` (Core 0.4.3).

## Próximo passo: M3 (a definir)

O usuário ainda não definiu o M3. Na próxima sessão, pergunte o objetivo e escreva `docs/plano-m3.md` no plan mode.

## Pendências

- Mods de exemplo não testados no 1.4.6: multiplayer, melhorias de capacidade do Mysterious Chest (depende de progressão; decisão do usuário: pendente), Randomizer Chest Loot e Starting Items (só na criação de mundo).
- `build.bat`/`deploy.bat` (Windows) não foram alterados nem testados com o `Directory.Build.props` (ele só age fora do Windows).
- Acompanhar o upstream (`Inidar1/terraria-modder`). Conferido em 2026-12-05: sem mudanças. O último push foi em 2026-11-24, o mesmo dia do lançamento do 1.4.6, então o autor pode publicar suporte oficial.
