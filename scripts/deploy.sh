#!/usr/bin/env bash
# Deploy no Linux: espelha o deploy.bat em duas etapas.
#
#   scripts/deploy.sh [--mods id1,id2]
#       (usuário t) copia build/ para $OUT_DIR no layout do jogo:
#       TerrariaModder/core/... e TerrariaModder/mods/<id>/ (com manifest.json).
#       --mods limita aos ids de mod listados (padrão: todos os compilados).
#       Também copia este script para $OUT_DIR/deploy.sh.
#
#   $OUT_DIR/deploy.sh --install [--with-core]
#       (usuário r) copia de $OUT_DIR para $GAME_DIR/TerrariaModder.
#       Só os mods por padrão; --with-core também instala o Core e o Harmony.
#       O que for sobrescrito vai antes para $GAME_DIR/TerrariaModder.bak-<data>/.
#       config.json e config.ini existentes nunca são sobrescritos.
#
# Variáveis: OUT_DIR (padrão /tmp/terraria-out),
#            GAME_DIR (padrão /mnt/transition/SteamLibrary/steamapps/common/Terraria)
set -euo pipefail

OUT_DIR="${OUT_DIR:-/tmp/terraria-out}"
GAME_DIR="${GAME_DIR:-/mnt/transition/SteamLibrary/steamapps/common/Terraria}"
MODDER="TerrariaModder"

die() { echo "ERRO: $*" >&2; exit 1; }
usage_hint() { echo "Uso: scripts/deploy.sh [--mods id1,id2] | deploy.sh --install [--with-core] (detalhes: --help)"; }

# Lê o primeiro "id" do manifest.json (o do mod, não os de keybinds).
manifest_id() { grep -m1 '"id"' "$1" | sed -E 's/.*"id"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/'; }

stage() {
    local only="$1"
    cd "$(dirname "$0")/.."
    [ -f build/core/TerrariaModder.Core.dll ] || die "Core não compilado. Rode scripts/build.sh antes."

    # Confere os ids pedidos em --mods antes de apagar a saída anterior.
    if [ -n "$only" ]; then
        local want all_ids=() m
        for m in src/*/manifest.json; do all_ids+=("$(manifest_id "$m")"); done
        IFS=',' read -ra want <<< "$only"
        for id in "${want[@]}"; do
            [[ " ${all_ids[*]} " == *" $id "* ]] || die "mod '$id' não existe. Ids válidos: ${all_ids[*]}"
        done
    fi

    local dst="$OUT_DIR/$MODDER"
    rm -rf "$dst"
    mkdir -p "$dst/core/deps" "$dst/core/logs" "$dst/core/Docs" "$dst/core/assets" "$dst/mods"

    cat > "$dst/core/config.json" <<'EOF'
{
    "rootFolder": "TerrariaModder",
    "coreFolder": "core",
    "depsFolder": "core/deps",
    "modsFolder": "mods",
    "logsFolder": "core/logs",
    "logLevel": "info"
}
EOF
    cat > "$dst/core/config.ini" <<'EOF'
rootFolder=TerrariaModder
coreFolder=core
depsFolder=core/deps
modsFolder=mods
logsFolder=core/logs
EOF

    echo "Copiando Core..."
    cp build/core/TerrariaModder.Core.dll "$dst/core/"
    [ -f build/core/0Harmony.dll ] && cp build/core/0Harmony.dll "$dst/core/deps/"
    cp src/Core/README.md src/Core/THIRD-PARTY-NOTICES.md "$dst/core/Docs/" 2>/dev/null || true
    cp src/Core/Assets/icon.png "$dst/core/assets/" 2>/dev/null || true

    local count=0 dir name id
    for dir in src/*/; do
        name="$(basename "$dir")"
        [ "$name" = "Core" ] && continue
        [ -f "src/$name/manifest.json" ] || continue
        id="$(manifest_id "src/$name/manifest.json")"
        [ -n "$id" ] || { echo "AVISO: $name sem \"id\" no manifest.json, pulado"; continue; }
        if [ -n "$only" ] && [[ ",$only," != *",$id,"* ]]; then continue; fi
        if [ ! -f "build/plugins/$name.dll" ]; then
            echo "AVISO: build/plugins/$name.dll não existe, $id pulado"
            continue
        fi
        echo "Copiando $id..."
        mkdir -p "$dst/mods/$id"
        cp "build/plugins/$name.dll" "src/$name/manifest.json" "$dst/mods/$id/"
        cp "src/$name/README.md" "src/$name/icon.png" "$dst/mods/$id/" 2>/dev/null || true
        [ -d "src/$name/assets" ] && cp -r "src/$name/assets" "$dst/mods/$id/"
        count=$((count + 1))
    done

    cp "$0" "$OUT_DIR/deploy.sh"
    chmod -R a+rX "$OUT_DIR"
    echo
    echo "========================================"
    echo "Pronto em $OUT_DIR: Core + $count mod(s)"
    echo "Para instalar (usuário r): $OUT_DIR/deploy.sh --install [--with-core]"
    echo "========================================"
}

# Copia src para dst; se dst existir, guarda antes uma cópia em $BAK (mesmo caminho relativo).
install_file() {
    local src="$1" rel="$2" dst="$GAME_DIR/$MODDER/$2"
    if [ -e "$dst" ] && cmp -s "$src" "$dst"; then
        SAME=$((SAME + 1)); return   # já igual: sem cópia nem backup
    fi
    if [ -e "$dst" ]; then
        mkdir -p "$(dirname "$BAK/$rel")"
        cp -a "$dst" "$BAK/$rel"
        BACKED=$((BACKED + 1))
    fi
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
}

install() {
    local with_core="$1"
    local src="$OUT_DIR/$MODDER"
    [ -d "$src/mods" ] || die "$src não existe. Rode scripts/deploy.sh (usuário t) antes."
    [ -d "$GAME_DIR" ] || die "pasta do jogo não encontrada: $GAME_DIR (defina GAME_DIR=/caminho/do/Terraria)"
    if [ "$with_core" = 0 ] && [ ! -f "$GAME_DIR/$MODDER/core/TerrariaModder.Core.dll" ]; then
        die "não há Core instalado em $GAME_DIR/$MODDER. Use --with-core."
    fi

    BAK="$GAME_DIR/$MODDER.bak-$(date +%Y%m%d-%H%M%S)"
    local suffix=1 base="$BAK"
    while [ -e "$BAK" ]; do BAK="$base-$suffix"; suffix=$((suffix + 1)); done
    BACKED=0 SAME=0
    local f rel n_files=0
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"
        case "$rel" in
            core/*)
                [ "$with_core" = 1 ] || continue   # sem --with-core, nada em core/ é tocado
                case "$rel" in
                    core/config.json|core/config.ini)
                        [ -e "$GAME_DIR/$MODDER/$rel" ] && continue ;;   # nunca sobrescreve a configuração
                esac ;;
        esac
        local before=$SAME
        install_file "$f" "$rel"
        [ "$SAME" = "$before" ] && n_files=$((n_files + 1))
    done < <(find "$src" -type f -print0 | sort -z)
    [ "$with_core" = 1 ] && mkdir -p "$GAME_DIR/$MODDER/core/logs"

    echo "========================================"
    echo "Instalado em $GAME_DIR/$MODDER: $n_files arquivo(s) copiado(s), $SAME já iguais"
    [ "$with_core" = 1 ] && echo "Core: instalado" || echo "Core: mantido (o instalado não foi tocado)"
    echo "Mods: $(cd "$src/mods" && ls | paste -sd' ')"
    if [ "$BACKED" -gt 0 ]; then
        echo "Backup de $BACKED arquivo(s) sobrescrito(s): $BAK"
        echo "Para desfazer: cp -a \"$BAK\"/. \"$GAME_DIR/$MODDER\"/"
    else
        echo "Backup: nada foi sobrescrito"
    fi
    echo "========================================"
    echo "Próximo passo: abrir o Terraria pela Steam (injetor), apertar F6 e conferir os mods."
    echo "Logs do Core: $GAME_DIR/$MODDER/core/logs"
}

mode=stage with_core=0 only=""
while [ $# -gt 0 ]; do
    case "$1" in
        --install) mode=install ;;
        --with-core) with_core=1 ;;
        --mods) [ $# -ge 2 ] || die "--mods precisa de uma lista de ids separados por vírgula"; only="$2"; shift ;;
        -h|--help) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//;p}' "$0"; exit 0 ;;
        *) usage_hint >&2; die "opção desconhecida: $1" ;;
    esac
    shift
done
if [ "$mode" = install ] && [ -n "$only" ]; then usage_hint >&2; die "--mods vale só na etapa de cópia (sem --install)"; fi
if [ "$mode" = stage ] && [ "$with_core" = 1 ]; then usage_hint >&2; die "--with-core vale só com --install"; fi

if [ "$mode" = install ]; then install "$with_core"; else stage "$only"; fi
