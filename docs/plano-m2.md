# Plano M2: mod OldManSpawn (jogador começa ao lado do Old Man)

**Estado:** aprovado em 2026-12-05; a implementar em sessão nova.

## Contexto
O M1 deixou build e deploy funcionando no Linux (Core 0.4.3, Terraria 1.4.6, Proton). O M2 é o primeiro mod próprio, para teste: ao entrar no mundo, o jogador aparece ao lado do NPC Old Man (`NPCID.OldMan`, tipo 37, na entrada da Dungeon antes do Skeletron).

## Decisões do usuário (2026-12-05)
- **Momento:** só ao entrar no mundo. Ao morrer, renasce no spawn normal.
- **Sem Old Man** (ex.: Skeletron derrotado): leva para a entrada da Dungeon (`Main.dungeonX/Y`).
- **Config:** liga/desliga no F6 (padrão ligado).
- **Id:** `old-man-spawn`, nome "Old Man Spawn", pasta `src/OldManSpawn`.
- Só single-player (regra do projeto). Em multiplayer o mod não faz nada.

## PRIORIDADES (ordem)
1. **A. Mod:** `src/OldManSpawn` a partir de `templates/ModTemplate`; `docs/plano-m2.md`.
2. **B. Build, deploy e teste humano.**
3. **C. Fechamento:** `docs/progresso.md`.

## METAS (com medidor)
- Build: `scripts/build.sh` compila Core + 14 mods, 0 erros (`build/logs/OldManSpawn.log`).
- Log do Core no teste: `Loaded 2 mod(s)` (SkipIntro + OldManSpawn), 0 linhas `ERROR`/`WARN`, uma linha `[old-man-spawn] Teleported next to Old Man at (x, y)` por entrada no mundo.
- No jogo: jogador aparece a ≤ 3 tiles do Old Man ao entrar; após morrer, renasce no spawn normal.

## ESPECIFICAÇÃO
- **A1. Arquivos:** `src/OldManSpawn/{OldManSpawn.csproj, manifest.json, Mod.cs, README.md}`.
  - `.csproj`: cópia do `src/SkipIntro/SkipIntro.csproj` com `AssemblyName`/`RootNamespace` = `OldManSpawn` (o `Directory.Build.props` do M1 resolve as referências no Linux).
  - `manifest.json`: `id` `old-man-spawn`, `version` `1.0.0`, `framework_version` `>=0.2.0`, `author` `BornSaint`, `entry_dll` `OldManSpawn.dll`, `multiplayer` `client-only`. Sem keybinds.
- **A2. Config** (`OldManSpawnConfig : ModConfig`, padrão do template): `Enabled` (bool, `true`) e `DistanceTiles` (int, `Range(1, 10)`, padrão `2`): distância lateral do Old Man. O valor fica no JSON de config, não fixo no código.
- **A3. Lógica** (`Mod : ModBase, IModLifecycle`):
  - `GameEvents.OnWorldLoad` → `_pending = true`. `GameEvents.OnWorldUnload`/`OnReturnToMenu` → `_pending = false`.
  - `FrameEvents.OnPostUpdate`: se `_pending` e `Main.netMode == 0` e `!Main.gameMenu` e o jogador local está ativo → teleporta e zera `_pending`. Teleporte no Update, não dentro do postfix de `Player.Spawn` (mesmo cuidado do AdminPanel, `src/AdminPanel/Mod.cs:740`). Com `Enabled = false`, só zera `_pending`.
  - **Alvo:** primeiro `Main.npc[i]` com `active && type == NPCID.OldMan`. Posição: `X = npc.Center.X + DistanceTiles*16 - player.width/2`, `Y = npc.Bottom.Y - player.height` (pés no mesmo chão).
  - **Fallback:** sem Old Man e `Main.dungeonX/Y > 0` → fórmula do AdminPanel (`dungeonX*16 + 8 - 10`, `dungeonY*16 - 42`, `src/AdminPanel/Mod.cs:892`). Sem Dungeon → não faz nada e loga `Info`.
  - **Teleporte:** `player.Teleport(new Vector2(x, y), 1, 0)`, como `TeleportPlayer` em `src/AdminPanel/Mod.cs:1004`. Tudo em `try/catch` com `_log.Error`.
  - `Unload`: desinscreve os eventos.
- **A4. README.md** curto: o que faz, config, limitação (single-player).

## VERIFICAÇÃO
- `scripts/build.sh` e conferir `build/logs/OldManSpawn.log` (o script só falha pelo Core ou SkipIntro; checar o log deste mod à mão).
- `scripts/deploy.sh --mods skip-intro old-man-spawn` e, pela ponte do `r`, `/tmp/terraria-out/deploy.sh --install`. Se `/tmp/terraria-in` ou a ponte sumiram (boot), pedir ao usuário.
- **Teste humano (o usuário faz):** (1) mundo com Old Man: aparece ao lado dele; (2) morrer: renasce no spawn normal; (3) F6 → desligar → sair e reentrar: spawn normal; (4) se houver mundo com Skeletron derrotado: entrada da Dungeon. Enviar o log do Core.
- Crítico cego (skill `critico-cego`) no fim do bloco A, sobre o README, o manifest e a saída do build, contra esta especificação.

## LIMITES DO CICLO
- Não alterar o Core, `build.sh`/`deploy.sh` nem outros mods.
- Sem decompilação; se um membro (`Player.Teleport`, `NPC.Bottom`, `Main.dungeonX`) não existir no 1.4.6, listar por Cecil (só metadados) e perguntar ao usuário.
- No máximo 2 rodadas de correção após o teste humano; depois disso, registrar em Pendências.

## PRONTO QUANDO
- O mod compila no Linux, aparece no F6 e os itens (1)–(3) do teste humano passam, sem `ERROR`/`WARN` no log (confirmado pelo usuário).
- `docs/progresso.md` atualizado (M2 feito, próximo passo) e commits por bloco com push, mensagens terminando em "(M2, bloco X)".
