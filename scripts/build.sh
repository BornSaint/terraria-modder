#!/usr/bin/env bash
# Build no Linux: espelha o build.bat. Usa o Directory.Build.props da raiz.
# Uso: [TERRARIA_DIR=/caminho] scripts/build.sh [opções extras do dotnet build]
#   TERRARIA_DIR: pasta com Terraria.exe, 0Harmony.dll e xna/ (padrão: /tmp/terraria-in)
# Sai com 1 só se o Core ou o SkipIntro falharem.
set -u
cd "$(dirname "$0")/.."

TERRARIA_DIR="${TERRARIA_DIR:-/tmp/terraria-in}"
REQUIRED_MOD="SkipIntro"
LOG_DIR="build/logs"

echo "========================================"
echo "Compilando o TerrariaModder (Linux)"
echo "========================================"

# Confere os arquivos do jogo antes de compilar.
missing=()
# WineMono.FNA.dll: destino dos encaminhadores Microsoft.Xna.Framework* do Proton; só é usado na compilação.
for f in Terraria.exe 0Harmony.dll xna/Microsoft.Xna.Framework.dll xna/Microsoft.Xna.Framework.Graphics.dll xna/Microsoft.Xna.Framework.Game.dll xna/WineMono.FNA.dll; do
    [ -f "$TERRARIA_DIR/$f" ] || missing+=("$TERRARIA_DIR/$f")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "ERRO: faltam arquivos do jogo (TERRARIA_DIR=$TERRARIA_DIR):"
    printf '  %s\n' "${missing[@]}"
    echo "Build abortado."
    exit 1
fi

mkdir -p build/core build/plugins "$LOG_DIR"

# Mostra o primeiro erro do compilador, sem o caminho absoluto do projeto.
first_error() {
    grep -m1 ': error ' "$1" | sed -e 's| \[[^]]*\]$||' -e "s|$PWD/||" -e 's|^|      primeiro erro: |'
}
props=("-p:TerrariaDir=$TERRARIA_DIR")

echo "Compilando FnaRefRewriter (ferramenta de build)..."
if ! dotnet build tools/FnaRefRewriter/FnaRefRewriter.csproj -c Release --nologo -v q > "$LOG_DIR/FnaRefRewriter.log" 2>&1; then
    echo "ERRO: FnaRefRewriter falhou (log: $LOG_DIR/FnaRefRewriter.log). Build abortado."
    exit 1
fi
echo "      FnaRefRewriter OK"

echo "Compilando Core..."
if ! dotnet build src/Core/TerrariaModder.Core.csproj -c Release --nologo -v q "${props[@]}" "$@" > "$LOG_DIR/Core.log" 2>&1; then
    echo "      ERRO: Core falhou ($(grep -c ': error ' "$LOG_DIR/Core.log") linhas de erro, log: $LOG_DIR/Core.log)"
    first_error "$LOG_DIR/Core.log"
    echo "Build abortado: sem o Core os mods não compilam."
    exit 1
fi
echo "      Core OK"

count=0; failed=(); required_status="não encontrado"
for dir in src/*/; do
    name="$(basename "$dir")"
    [ "$name" = "Core" ] && continue
    proj="src/$name/$name.csproj"
    [ -f "$proj" ] || continue
    count=$((count + 1))
    echo "Compilando $name..."
    if dotnet build "$proj" -c Release --nologo -v q "${props[@]}" "$@" > "$LOG_DIR/$name.log" 2>&1; then
        echo "      $name OK"
        [ "$name" = "$REQUIRED_MOD" ] && required_status="OK"
    else
        echo "      ERRO: $name falhou ($(grep -c ': error ' "$LOG_DIR/$name.log") linhas de erro, log: $LOG_DIR/$name.log)"
        first_error "$LOG_DIR/$name.log"
        failed+=("$name")
        [ "$name" = "$REQUIRED_MOD" ] && required_status="ERRO"
    fi
done

echo
echo "========================================"
echo "Core: OK"
echo "$REQUIRED_MOD (obrigatório): $required_status"
echo "Mods: $((count - ${#failed[@]})) de $count compilaram"
[ ${#failed[@]} -gt 0 ] && echo "Falharam: ${failed[*]}"
echo "========================================"
if [ "$required_status" != "OK" ]; then
    echo "ERRO: $REQUIRED_MOD é obrigatório e não compilou (log: $LOG_DIR/$REQUIRED_MOD.log)."
    exit 1
fi
exit 0
