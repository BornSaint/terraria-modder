# Plano M1: Core e injetor rodando no Terraria 1.4.6 (single-player)

## Contexto
No 1.4.6 o F6 não abre o menu de mods. Objetivo: diagnosticar pelo log, corrigir os alvos de reflexão/Harmony do Core e compilar no Linux, sem depender do upstream. Ao aprovar, este plano é copiado para `docs/plano-m1.md` (primeiro commit).

## Decisões do usuário (2026-12-05)
- Jogo em `/mnt/transition/SteamLibrary/steamapps/common/Terraria` (só o `r` lê). O `r` copia os arquivos para `/tmp/terraria-in`; o `t` só lê dali.
- Deploy: eu gero a saída em `/tmp/terraria-out` + `deploy.sh`; o `r` roda o script. Não mexo em outros diretórios via socat sem permissão.
- Sem cópia do 1.4.5.8: o diff é "alvos que o Core procura × 1.4.6".
- Só o SkipIntro precisa funcionar; os outros 12 só tentam compilar (falha deles não bloqueia).
- Build Linux por `Directory.Build.props` novo na raiz; `.csproj` originais intactos. NuGet do nuget.org liberado.

## Pedido ao r (antes do bloco A)
```bash
G=/mnt/transition/SteamLibrary/steamapps/common/Terraria
P=/mnt/transition/SteamLibrary/steamapps/compatdata/105600/pfx/drive_c/windows/Microsoft.NET/assembly/GAC_32
mkdir -p /tmp/terraria-in/xna /tmp/terraria-in/logs
cp "$G/Terraria.exe" "$G"/TerrariaInjector.log /tmp/terraria-in/
cp -r "$G/TerrariaModder/core/logs/." /tmp/terraria-in/logs/
cp "$G"/TerrariaModder/core/deps/*.dll /tmp/terraria-in/ 2>/dev/null   # 0Harmony, Mono.Cecil
find "$P" -name 'Microsoft.Xna.Framework*.dll' -exec cp {} /tmp/terraria-in/xna/ \;
chmod -R a+rX /tmp/terraria-in
```
(Caminhos de deps/logs serão conferidos com `ls` antes; se algo não existir, o `r` me manda o `ls`.)

## PRIORIDADES (ordem)
1. A. Diagnóstico pelos logs (barato, decide o resto).
2. B. Ferramenta de diff de metadados (`tools/MetaDiff`, net8.0 + Mono.Cecil).
3. C. Correções no Core + valores de versão em dados.
4. D. Build Linux (`Directory.Build.props`) + `scripts/deploy.sh`.
5. E. Fechamento: `docs/progresso.md`.
(D pode ser adiantado se C precisar compilar para testar; a ordem de commits fica A→E.)

## ESPECIFICAÇÃO
- **A:** anotar em `docs/progresso.md` o primeiro erro do `TerrariaInjector.log` e do log de sessão mais novo do Core. Decidir se o injetor atual serve (pergunta ao usuário se não servir; incluir código do injetor fica fora do M1 salvo aprovação).
- **B:** `tools/MetaDiff` (README). Entrada: `Terraria.exe` + `tools/MetaDiff/targets.json` (tipo, membro, tipo de membro, assinatura esperada, arquivo de origem). Saída: tabela texto `OK | AUSENTE | ASSINATURA_MUDOU` e código de saída 1 se houver quebra. A lista de alvos é extraída por grep dos ~230 usos de `AccessTools`/`GetMethod`/`GetField`/`[HarmonyPatch]` em `src/Core` (worker-haiku extrai para JSON; eu confiro amostra).
- **C:** corrigir cada alvo AUSENTE/ASSINATURA_MUDOU; priorizar o caminho do F6 (`UI/`, `Input/`, `PluginLoader.cs`, `UI/ModMenu.cs`) e `Events/EventPatches.cs`. Valores dependentes de versão (`MessageID.Count` em `Net/PacketIds.cs`, 6145 em `Assets/AssetSystem.cs:308`) passam a ser lidos de arquivo de dados (`core/version-data.json` ou leitura por reflexão do próprio jogo, com o JSON como fallback). `Net/` e `Server/` só precisam compilar.
- **D:** `Directory.Build.props` condicional a `'$(OS)' != 'Windows_NT'`: adiciona `Microsoft.NETFramework.ReferenceAssemblies` e reescreve `HintPath` de Terraria/XNA/Harmony para `$(TerrariaDir)` (padrão `/tmp/terraria-in`). `scripts/build.sh` (Core + mods, como `build.bat`) e `scripts/deploy.sh` (copia `build/` → `/tmp/terraria-out`; modo `--install` que o `r` roda para copiar de `/tmp/terraria-out` para a pasta do jogo, com backup do que sobrescrever).
- **E:** relatório no formato da seção 4 do WORK_TEMPLATE.

## METAS (medidor)
- MetaDiff no 1.4.6: 0 alvos quebrados no caminho do Core usado em single-player (Net/Server podem ficar listados como conhecidos).
- `scripts/build.sh`: Core e SkipIntro compilam com 0 erros; nº de mods restantes que compilam anotado.
- Log do Core após teste humano: 0 linhas de erro de patch.

## VERIFICAÇÃO
- Sem suíte automatizada: verificação = `scripts/build.sh` + `dotnet run --project tools/MetaDiff -- /tmp/terraria-in/Terraria.exe`.
- Crítico cego (skill critico-cego) ao fim de cada bloco sobre as saídas (relatório do MetaDiff, log de build, README), não sobre o código; nova instância até sobrarem só menores.
- **Pendente (teste humano):** o `r` roda `deploy.sh --install`, abre o jogo pelo injetor, aperta F6, confirma o menu e o SkipIntro, e copia os logs novos para `/tmp/terraria-in`.

## LIMITES DO CICLO
- Sem decompilação completa: só metadados (Cecil/Reflection). Corpo de método: peço ao usuário que cole do ILSpy.
- Não versionar Terraria.exe/XNA. Nada em `mod-manager/`. Não alterar os `.csproj` originais.
- Só toco `/tmp/terraria-in` (leitura) e `/tmp/terraria-out` (escrita); limpo o que criei em /tmp ao fim.
- Se o injetor não servir no 1.4.6: paro e pergunto (substituí-lo vira M1.1 ou M2).
- Commits por bloco em português, terminando com "(M1, bloco X)", push para `origin main`.

## PRONTO QUANDO
No 1.4.6, abrindo pelo injetor, F6 abre o menu de mods, o SkipIntro carrega e o log do Core não mostra erro de patch (confirmado pelo usuário). Build do Core e do SkipIntro verde no Linux; `docs/progresso.md` atualizado e M1 marcado feito.
