# Plano M1: build no Linux e teste de mods no Terraria 1.4.6 (single-player)

**Estado:** feito em 2026-12-05. Resultado e desvios em [`progresso.md`](progresso.md#m1-build-no-linux-e-teste-de-mods-no-terraria-146).

## Contexto
O Core 0.4.3 já carrega sem erro no 1.4.6 pelo injetor (F6 abre o menu, log sem ERROR/WARN, "Loaded 0 mod(s)"). O diagnóstico, o diff de metadados e as correções do plano antigo saem. Falta compilar o Core e os mods no Linux e confirmar que mods carregam. Este plano substitui `docs/plano-m1.md` (primeiro commit, bloco A).

## Decisões do usuário (2026-12-05)
- Jogo em `/mnt/transition/SteamLibrary/steamapps/common/Terraria` (só o `r` lê). Entrada em `/tmp/terraria-in` (o `t` só lê); saída em `/tmp/terraria-out`; o `r` roda `scripts/deploy.sh --install`.
- Injetor atual serve. Proton Experimental, prefixo em `/home/r/proton-pfx/105600`.
- Só o SkipIntro precisa funcionar; os outros 12 mods só tentam compilar (falha não bloqueia).
- Build Linux por `Directory.Build.props` novo na raiz; `.csproj` originais intactos. NuGet do nuget.org liberado.
- Deploy instala só os mods; o Core 0.4.3 instalado fica (`--with-core` opcional).
- No teste, instalar só o SkipIntro.
- A 1.4.6 Windows usa FNA. O `Terraria.exe` referencia os nomes `Microsoft.Xna.Framework*` (visto por `strings`); falta saber onde esses assemblies estão.

## Estado de `/tmp/terraria-in` (conferido)
`Terraria.exe` (Windows, 14:28), `0Harmony.dll`, `Mono.Cecil.dll`, `logs/` (injetor + sessão). `xna/` vazio.

## PRIORIDADES (ordem)
1. **A. Build no Linux:** descobrir a referência do `Microsoft.Xna.Framework`, `Directory.Build.props`, `scripts/build.sh`.
2. **B. Deploy:** `scripts/deploy.sh` (`build/` → `/tmp/terraria-out`; `--install` com backup).
3. **C. Teste de mods:** instalar só o SkipIntro; teste humano.
4. **D. Fechamento:** `docs/progresso.md`.

## ESPECIFICAÇÃO
- **A1. Referência do XNA/FNA:** listar por Cecil (só metadados) as `AssemblyReferences` e os `EmbeddedResources` do `Terraria.exe`.
  - Se o FNA estiver embutido como recurso: extrair para `/tmp/terraria-build/` e referenciar dali.
  - Se for um assembly solto na pasta do jogo: pedir ao `r` que copie para `/tmp/terraria-in/xna/` (comando abaixo).
  - Se nenhum dos dois: parar e perguntar ao usuário.
- **A2. `Directory.Build.props`** condicional a `'$(OS)' != 'Windows_NT'`: `TerrariaDir` (padrão `/tmp/terraria-in`), pacote `Microsoft.NETFramework.ReferenceAssemblies`, e um target antes de `ResolveAssemblyReferences` que troca o `HintPath` de `Terraria`, `0Harmony` e `Microsoft.Xna.Framework*` pelos caminhos do Linux. Os nomes e caminhos ficam em propriedades do props, não espalhados.
- **A3. `scripts/build.sh`:** espelha o `build.bat`. Compila `src/Core/TerrariaModder.Core.csproj` (falha aborta) e cada `src/<Mod>/<Mod>.csproj`; imprime OK/ERRO por mod e o total. Código de saída 1 só se o Core ou o SkipIntro falharem.
- **B. `scripts/deploy.sh`:** sem argumento, copia `build/` para `/tmp/terraria-out` no layout do `deploy.bat` (`TerrariaModder/core`, `TerrariaModder/mods/<id>/` com `manifest.json`). Com `--install` (rodado pelo `r`): copia de `/tmp/terraria-out` para a pasta do jogo e guarda o que sobrescrever em `TerrariaModder.bak-<data>/`. Não instala o Core por padrão (o 0.4.3 instalado já funciona); `--with-core` instala o Core compilado.
- **C.** Instalar só o SkipIntro (os outros só compilam). O `r` abre o jogo, aperta F6, confirma os mods no menu e copia os logs novos para `/tmp/terraria-in/logs`. Eu leio o log: mods carregados e 0 linhas `ERROR` de patch.
- **D.** Relatório no formato da seção 4 do WORK_TEMPLATE, M1 marcado feito, "Próximo passo" escrito.

## Pedido ao r (só se A1 mostrar assembly solto)
```bash
G=/mnt/transition/SteamLibrary/steamapps/common/Terraria
ls "$G"/*.dll
cp "$G"/<DLLs indicadas> /tmp/terraria-in/xna/ && chmod -R a+rX /tmp/terraria-in
```

## METAS (medidor)
- `scripts/build.sh`: Core e SkipIntro com 0 erros; nº de mods restantes que compilam anotado.
- Log do Core após o teste: SkipIntro em "Loaded N mod(s)" e 0 linhas de erro de patch.

## VERIFICAÇÃO
- Sem suíte automatizada: `scripts/build.sh` verde para Core e SkipIntro; `scripts/deploy.sh` gera a árvore esperada em `/tmp/terraria-out` (conferida com `find`).
- Crítico cego (skill critico-cego) no fim dos blocos A e B sobre as saídas (log do build, árvore do deploy, mensagens dos scripts), não sobre o código. Nova instância até sobrarem só menores.
- **Pendente (teste humano):** o `r` roda `deploy.sh --install`, abre o jogo pelo injetor, aperta F6, confirma o SkipIntro e manda os logs.

## LIMITES DO CICLO
- Sem decompilação: só metadados (Cecil/Reflection). Bloqueio: paro e aviso.
- Não versionar `Terraria.exe`, FNA/XNA nem DLLs do jogo. Nada em `mod-manager/`. `.csproj` originais intactos.
- Leio `/tmp/terraria-in`; escrevo só em `/tmp/terraria-out` e `/tmp/terraria-build`; apago o que criei em /tmp no fim.
- Mod que não compilar por API do 1.4.6: anotado em "Pendências", não corrigido neste marco.
- Commits por bloco em português, terminando com "(M1, bloco X)", push para `origin main`.

## PRONTO QUANDO
Build do Core e do SkipIntro verde no Linux; no 1.4.6, abrindo pelo injetor, F6 abre o menu, o SkipIntro carrega e o log do Core não mostra erro de patch (confirmado pelo usuário); `docs/progresso.md` atualizado e M1 marcado feito.
