#!/usr/bin/env bash
set -euo pipefail

# Pure Bash installer for framework files (project or global home)
# Default: audit-only, never overwrites conflicts. Zero Python required.

TARGET=""
IS_GLOBAL=false
APPLY=false
ON_CONFLICT=""
OPTIONAL_SPECS=()
ALL_KNOWN_SPECS=(
    "zabbix-specialist"
    "grafana-specialist"
    "ansible-specialist"
    "loki-specialist"
    "prometheus-specialist"
    "netops-specialist"
    "sre-incident-specialist"
    "database-tuning-specialist"
    "proxmox-specialist"
    "shell-python-specialist"
    "docker-kubernetes-specialist"
    "frontend-specialist"
)

add_specialist() {
    local spec="$1"
    if [ "${#OPTIONAL_SPECS[@]}" -gt 0 ]; then
        for s in "${OPTIONAL_SPECS[@]}"; do
            if [ "$s" = "$spec" ]; then return 0; fi
        done
    fi
    OPTIONAL_SPECS+=("$spec")
}

usage() {
    cat <<'EOF'
Uso: install.sh [opções]

Opções gerais:
  --target <caminho>  Diretório de destino (instalação por projeto)
  --global, -g        Instalação no ambiente global do usuário
  --apply             Aplica as alterações no disco (padrão é auditoria)
  --on-conflict <acao>
                      Como tratar arquivos existentes com conteúdo diferente:
                        abort   aborta sem gravar nada (padrão não interativo)
                        keep    mantém o arquivo existente
                        backup  move o existente para <arquivo>.bak-<data> e instala o novo
                      Com --apply em terminal interativo e sem esta opção, pergunta por arquivo.
  -h, --help          Exibe esta mensagem de ajuda

Especialistas de domínio opcionais:
  --with-zabbix-specialist          Instala o especialista Zabbix
  --with-grafana-specialist         Instala o especialista Grafana (Grafana 12 / HTML Graphics)
  --with-ansible-specialist         Instala o especialista Ansible (playbooks/roles/vault)
  --with-loki-specialist            Instala o especialista Loki (LogQL/Promtail/Alloy)
  --with-prometheus-specialist      Instala o especialista Prometheus (PromQL/exporters/alerting)
  --with-netops-specialist          Instala o especialista NetOps (SNMP/BGP/OSPF/VLANs)
  --with-sre-incident-specialist    Instala o especialista SRE Incident (Incident Command/SLOs)
                                    (alias: --with-sre-specialist)
  --with-database-tuning-specialist Instala o especialista Database Tuning (PostgreSQL/queries/locks)
                                    (alias: --with-db-tuning-specialist)
  --with-proxmox-specialist         Instala o especialista Proxmox VE (8.x/9.x, PBS, Ceph, ZFS, SDN)
  --with-shell-python-specialist    Instala o especialista Shell & Python (Bash/POSIX sh/Python 3.10+)
  --with-docker-kubernetes-specialist
                                    Instala o especialista Docker & Kubernetes (Compose/K8s/Helm)
  --with-frontend-specialist        Instala o especialista UX/UI e Frontend Moderno
                                    (alias: --with-ux-ui-specialist)
  --with-all-specialists            Instala todos os 12 especialistas de domínio acima
EOF
    exit "${1:-0}"
}

set_on_conflict() {
    ON_CONFLICT="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
    case "$ON_CONFLICT" in
        abort|keep|backup) ;;
        *)
            echo "Erro: valor inválido para --on-conflict: '$1' (use abort, keep ou backup)." >&2
            usage 1
            ;;
    esac
}

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            usage 0
            ;;
        --target)
            if [ $# -lt 2 ] || [ -z "$2" ] || [[ "$2" == -* ]]; then
                echo "Erro: --target exige um caminho." >&2
                usage 1
            fi
            TARGET="$2"
            shift 2
            ;;
        --target=*)
            TARGET="${1#--target=}"
            if [ -z "$TARGET" ]; then
                echo "Erro: --target exige um caminho." >&2
                usage 1
            fi
            shift
            ;;
        --global|-g)
            IS_GLOBAL=true
            shift
            ;;
        --apply)
            APPLY=true
            shift
            ;;
        --on-conflict)
            if [ $# -lt 2 ]; then
                echo "Erro: --on-conflict exige abort, keep ou backup." >&2
                usage 1
            fi
            set_on_conflict "$2"
            shift 2
            ;;
        --on-conflict=*)
            set_on_conflict "${1#--on-conflict=}"
            shift
            ;;
        --with-zabbix-specialist)
            add_specialist "zabbix-specialist"
            shift
            ;;
        --with-grafana-specialist)
            add_specialist "grafana-specialist"
            shift
            ;;
        --with-ansible-specialist)
            add_specialist "ansible-specialist"
            shift
            ;;
        --with-loki-specialist)
            add_specialist "loki-specialist"
            shift
            ;;
        --with-prometheus-specialist)
            add_specialist "prometheus-specialist"
            shift
            ;;
        --with-netops-specialist)
            add_specialist "netops-specialist"
            shift
            ;;
        --with-sre-specialist|--with-sre-incident-specialist)
            add_specialist "sre-incident-specialist"
            shift
            ;;
        --with-db-tuning-specialist|--with-database-tuning-specialist)
            add_specialist "database-tuning-specialist"
            shift
            ;;
        --with-proxmox-specialist)
            add_specialist "proxmox-specialist"
            shift
            ;;
        --with-shell-python-specialist)
            add_specialist "shell-python-specialist"
            shift
            ;;
        --with-docker-kubernetes-specialist)
            add_specialist "docker-kubernetes-specialist"
            shift
            ;;
        --with-frontend-specialist|--with-ux-ui-specialist)
            add_specialist "frontend-specialist"
            shift
            ;;
        --with-all-specialists)
            for s in "${ALL_KNOWN_SPECS[@]}"; do
                add_specialist "$s"
            done
            shift
            ;;
        -*)
            echo "Erro: Opção desconhecida: $1" >&2
            usage 1
            ;;
        *)
            if [ -z "$TARGET" ] && [ "$IS_GLOBAL" = false ]; then
                TARGET="$1"
                shift
            else
                echo "Erro: Argumento inesperado: $1" >&2
                usage 1
            fi
            ;;
    esac
done

if [ -z "$TARGET" ] && [ "$IS_GLOBAL" = false ]; then
    usage 1
fi

HOME_DIR="$(cd "$HOME" && pwd -P)"

# Lexical normalization (collapses //, . and ..) without following links.
normalize_path() {
    local IFS=/ seg out=""
    local -a stack=()
    set -f
    for seg in $1; do
        case "$seg" in
            ''|.) ;;
            ..)
                if [ "${#stack[@]}" -gt 0 ]; then
                    stack=("${stack[@]:0:${#stack[@]}-1}")
                fi
                ;;
            *) stack+=("$seg") ;;
        esac
    done
    if [ "${#stack[@]}" -gt 0 ]; then
        for seg in "${stack[@]}"; do out="$out/$seg"; done
    fi
    printf '%s\n' "${out:-/}"
}

RAW_TARGET=""
if [ -n "$TARGET" ]; then
    # Only "~" and "~/..." expand to HOME; "~foo" stays a literal relative name.
    case "$TARGET" in
        "~") TARGET="$HOME_DIR" ;;
        "~/"*) TARGET="$HOME_DIR/${TARGET#\~/}" ;;
    esac
    case "$TARGET" in
        /*) ;;
        *) TARGET="$PWD/$TARGET" ;;
    esac
    RAW_TARGET="$TARGET"
    TARGET="$(normalize_path "$TARGET")"
else
    TARGET="$HOME_DIR"
fi

# Safety check: refuse root
if [ "$TARGET" = "/" ]; then
    echo "Erro: Recusando instalar no caminho raiz '/'." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PACKAGE_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"

PAYLOAD_DIRS=("$PACKAGE_DIR/payload")
if [ "${#OPTIONAL_SPECS[@]}" -gt 0 ]; then
    for spec in "${OPTIONAL_SPECS[@]}"; do
        opt_payload="$PACKAGE_DIR/optional/$spec/payload"
        [ -d "$opt_payload" ] || { echo "Pacote opcional não encontrado: $opt_payload" >&2; exit 1; }
        PAYLOAD_DIRS+=("$opt_payload")
    done
fi

# Discover tool dot-directory in primary payload (e.g. .gemini, .claude, .cursor)
TOOL_DOT_DIR=""
for item in "${PAYLOAD_DIRS[0]}"/.*; do
    if [ -d "$item" ]; then
        base="$(basename "$item")"
        if [ "$base" != "." ] && [ "$base" != ".." ]; then
            TOOL_DOT_DIR="$base"
            break
        fi
    fi
done

check_chain_for_symlinks() {
    local check_path="$1"
    local cur="$check_path"
    while [ -n "$cur" ] && [ "$cur" != "/" ] && [ "$cur" != "." ]; do
        if [ -L "$cur" ]; then
            return 0
        fi
        local parent
        parent="$(dirname "$cur")"
        [ "$parent" = "$cur" ] && break
        cur="$parent"
    done
    return 1
}

check_parent_invalid() {
    local check_path="$1"
    local cur
    cur="$(dirname "$check_path")"
    while [ -n "$cur" ] && [ "$cur" != "/" ] && [ "$cur" != "." ]; do
        if [ -e "$cur" ] && [ ! -d "$cur" ]; then
            return 0
        fi
        local parent
        parent="$(dirname "$cur")"
        [ "$parent" = "$cur" ] && break
        cur="$parent"
    done
    return 1
}

# Refuse a link anywhere in the informed target chain (before any resolution).
# Both the normalized path and the raw absolute path (so "link/.." is caught).
if check_chain_for_symlinks "$TARGET" || { [ -n "$RAW_TARGET" ] && check_chain_for_symlinks "$RAW_TARGET"; }; then
    echo "Erro: Destino ou pai é link simbólico: $TARGET" >&2
    exit 1
fi

# Same directory as HOME (not a link at this point) counts as global.
if [ "$TARGET" = "$HOME_DIR" ] || { [ -d "$TARGET" ] && [ "$TARGET" -ef "$HOME_DIR" ]; }; then
    IS_GLOBAL=true
fi

ERRORS=()
PENDING_SOURCES=()
PENDING_DESTS=()

ALL_CHOICE=""
CHOICE=""
KEPT=0
BACKED=0
CONFLICT_ABORT=false
PENDING_HASHES=()
CONF_SRCS=()
CONF_DESTS=()
ANSWERED_ABORT=false
BACKUP_TS="$(date +%Y%m%d%H%M%S)"

file_hash() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum -- "$1" | cut -d' ' -f1
    else
        shasum -a 256 -- "$1" | cut -d' ' -f1
    fi
}

# First free "<dest>.bak-<timestamp>[-N]" name.
backup_name() {
    local bak="$1.bak-$BACKUP_TS" n=0
    while [ -e "$bak" ] || [ -L "$bak" ]; do
        n=$((n + 1))
        bak="$1.bak-$BACKUP_TS-$n"
    done
    printf '%s\n' "$bak"
}

# Interactive choice for one conflict; sets CHOICE (keep|backup|abort).
prompt_conflict() {
    local dest="$1" src="$2" ans
    if [ -n "$ALL_CHOICE" ]; then CHOICE="$ALL_CHOICE"; return 0; fi
    echo "Conflito: $dest"
    while true; do
        echo "[m] manter existente  [b] substituir com backup  [d] mostrar diff  [a] abortar   (M/B = aplicar a todos os restantes)"
        printf '> '
        if ! read -r ans; then
            echo
            ALL_CHOICE=abort; ANSWERED_ABORT=true; CHOICE=abort
            return 0
        fi
        ans="${ans#"${ans%%[![:space:]]*}"}"
        ans="${ans%"${ans##*[![:space:]]}"}"
        case "$ans" in
            m) CHOICE=keep; return 0 ;;
            M) CHOICE=keep; ALL_CHOICE=keep; return 0 ;;
            b) CHOICE=backup; return 0 ;;
            B) CHOICE=backup; ALL_CHOICE=backup; return 0 ;;
            a|A) ALL_CHOICE=abort; ANSWERED_ABORT=true; CHOICE=abort; return 0 ;;
            d|D)
                if command -v diff >/dev/null 2>&1; then
                    diff -u -- "$dest" "$src" || true
                else
                    echo "diff não disponível neste sistema."
                fi
                ;;
            *) echo "Opção inválida." ;;
        esac
    done
}

INTERACTIVE=false
if [ -z "$ON_CONFLICT" ] && [ "$APPLY" = true ] && [ -t 0 ] && [ -t 1 ]; then
    INTERACTIVE=true
fi

for payload in "${PAYLOAD_DIRS[@]}"; do
    [ -d "$payload" ] || { echo "Pacote opcional não encontrado: $payload" >&2; exit 1; }

    # Find all files recursively in deterministic sorted order
    # fd 3 carrega a lista; stdin fica livre para o prompt interativo.
    while IFS= read -r -d '' -u 3 source_file; do
        if [ -L "$source_file" ]; then
            ERRORS+=("Link no pacote: $source_file")
            continue
        fi
        if [ ! -f "$source_file" ]; then
            continue
        fi

        source_rel="${source_file#$payload/}"
        first_part="${source_rel%%/*}"

        if [ "$IS_GLOBAL" = true ] && [ -n "$TOOL_DOT_DIR" ] && [[ "$first_part" != .* ]]; then
            dest="$TARGET/$TOOL_DOT_DIR/$source_rel"
        else
            dest="$TARGET/$source_rel"
        fi

        if check_chain_for_symlinks "$dest"; then
            ERRORS+=("Link no destino: $dest")
            continue
        fi

        if check_parent_invalid "$dest"; then
            ERRORS+=("Pai não é diretório: $dest")
            continue
        fi

        if [ -e "$dest" ]; then
            if [ ! -f "$dest" ]; then
                ERRORS+=("Conflito, preservar e mesclar manualmente: $dest")
            elif cmp -s "$source_file" "$dest"; then
                echo "IDÊNTICO $dest"
            else
                # Resolvido depois da varredura, para não perguntar quando já há erro fatal.
                CONF_SRCS+=("$source_file")
                CONF_DESTS+=("$dest")
            fi
        else
            PENDING_SOURCES+=("$source_file")
            PENDING_DESTS+=("$dest")
            PENDING_HASHES+=("")
            echo "CRIAR $dest"
        fi
    done 3< <(find "$payload" \( -type f -o -type l \) -print0 | sort -z)
done

if [ "${#CONF_DESTS[@]}" -gt 0 ]; then
    for i in "${!CONF_DESTS[@]}"; do
        dest="${CONF_DESTS[$i]}"
        choice="$ON_CONFLICT"
        if [ -z "$choice" ]; then
            if [ "$INTERACTIVE" = true ] && [ "${#ERRORS[@]}" -eq 0 ]; then
                prompt_conflict "$dest" "${CONF_SRCS[$i]}"
                choice="$CHOICE"
            else
                choice=abort
            fi
        fi
        case "$choice" in
            keep)
                echo "MANTER (conflito; existente preservado) $dest"
                KEPT=$((KEPT + 1))
                ;;
            backup)
                echo "SUBSTITUIR (backup em $dest.bak-<data>) $dest"
                PENDING_SOURCES+=("${CONF_SRCS[$i]}")
                PENDING_DESTS+=("$dest")
                PENDING_HASHES+=("$(file_hash "$dest")")
                ;;
            *)
                ERRORS+=("Conflito (conteúdo diferente): $dest")
                CONFLICT_ABORT=true
                ;;
        esac
    done
fi

if [ "${#ERRORS[@]}" -gt 0 ]; then
    for err in "${ERRORS[@]}"; do
        echo "$err"
    done
    if [ "$CONFLICT_ABORT" = true ]; then
        if [ "$ON_CONFLICT" = abort ] || [ "$ANSWERED_ABORT" = true ]; then
            echo "Para resolver: use --on-conflict=keep|backup."
        else
            echo "Para resolver: rode com --apply em um terminal interativo, ou use --on-conflict=keep|backup."
        fi
    fi
    exit 1
fi

if [ "$APPLY" = false ]; then
    echo "Auditoria: ${#PENDING_SOURCES[@]} arquivo(s) a gravar, $KEPT mantido(s) em conflito; nenhuma alteração."
    exit 0
fi

# Apply changes with verification
BACKUPS=()
# Em qualquer saída com erro, lista os backups já feitos (nunca apaga conteúdo).
trap 'rc=$?; if [ "$rc" -ne 0 ] && [ "${#BACKUPS[@]}" -gt 0 ]; then echo "Backups já criados:" >&2; for b in "${BACKUPS[@]}"; do echo "Backup: $b" >&2; done; fi' EXIT
for i in "${!PENDING_SOURCES[@]}"; do
    src="${PENDING_SOURCES[$i]}"
    dest="${PENDING_DESTS[$i]}"

    if check_chain_for_symlinks "$dest"; then
        echo "Destino tornou-se link; instalação interrompida: $dest" >&2
        exit 1
    fi

    MADE_BAK=""
    if [ -n "${PENDING_HASHES[$i]}" ]; then
        if [ -L "$dest" ] || [ ! -f "$dest" ] || [ "$(file_hash "$dest")" != "${PENDING_HASHES[$i]}" ]; then
            if [ "${#BACKUPS[@]}" -eq 0 ]; then
                echo "Falha: $dest mudou após a auditoria; nada foi sobrescrito." >&2
            else
                echo "Falha: $dest mudou após a auditoria; este arquivo não foi alterado." >&2
            fi
            exit 1
        fi
        bak="$(backup_name "$dest")"
        # mv -n não sobrescreve; confirma que o backup existe e o original saiu.
        if ! mv -n -- "$dest" "$bak" || [ ! -f "$bak" ] || [ -e "$dest" ] || [ -L "$dest" ]; then
            echo "Falha ao mover $dest para backup; instalação interrompida." >&2
            exit 1
        fi
        BACKUPS+=("$bak")
        BACKED=$((BACKED + 1))
        MADE_BAK="$bak"
    fi

    dest_dir="$(dirname "$dest")"
    mkdir -p "$dest_dir"

    # Exclusive create: with noclobber, ">" fails if dest exists (O_EXCL).
    if ( set -C; cat -- "$src" > "$dest" ); then
        :
    else
        if [ -z "$MADE_BAK" ]; then
            echo "Falha ao criar arquivo: $dest" >&2
        elif [ ! -e "$dest" ] && [ ! -L "$dest" ] && mv -n -- "$MADE_BAK" "$dest" && [ -f "$dest" ]; then
            unset 'BACKUPS[${#BACKUPS[@]}-1]'
            BACKED=$((BACKED - 1))
            echo "Falha ao criar arquivo: $dest; original restaurado." >&2
        else
            echo "Falha ao criar arquivo: $dest; original preservado em $MADE_BAK." >&2
        fi
        exit 1
    fi
done

trap - EXIT
msg="Instalados ${#PENDING_SOURCES[@]} arquivo(s)"
if [ "$KEPT" -gt 0 ] || [ "$BACKED" -gt 0 ]; then
    msg="$msg; $KEPT mantido(s) em conflito; $BACKED substituído(s) com backup"
fi
msg="$msg."
if [ "$BACKED" -eq 0 ]; then
    msg="$msg Configurações existentes preservadas."
fi
echo "$msg"
if [ "$BACKED" -gt 0 ]; then
    for b in "${BACKUPS[@]}"; do
        echo "Backup: $b"
    done
fi
