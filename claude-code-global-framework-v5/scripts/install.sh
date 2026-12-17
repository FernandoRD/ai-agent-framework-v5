#!/usr/bin/env bash
set -euo pipefail

# Pure Bash installer for framework files (project or global home)
# Default: audit-only (writes nothing), never overwrites conflicts.
# --uninstall removes only files identical to this package or to a known
# previous release (scripts/legacy-hashes.sha256); modified files are kept.

TARGET=""
IS_GLOBAL=false
APPLY=false
UNINSTALL=false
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
                      Resolução de arquivos existentes com conteúdo diferente:
                      abort (padrão sem terminal interativo), keep (preserva o
                      existente) ou backup (move o existente para
                      <arquivo>.bak-<data> e instala o do pacote). Com --apply
                      em terminal interativo, e sem esta opção, pergunta por arquivo
  --uninstall         Remove os arquivos instalados por este pacote que estejam
                      intactos; arquivos modificados são preservados. Combine com
                      as mesmas opções de destino e especialistas e com --apply
  -h, --help          Exibe esta mensagem de ajuda

Especialistas de domínio opcionais (cada um instala o agente nativo
.claude/agents/<nome>.md e a skill .claude/skills/<nome>/):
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
  --with-all-specialists            Instala todos os 11 especialistas de domínio acima
EOF
    exit "${1:-0}"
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
        --uninstall)
            UNINSTALL=true
            shift
            ;;
        --on-conflict|--on-conflict=*)
            if [ "$1" = "--on-conflict" ]; then
                if [ $# -lt 2 ]; then
                    echo "Erro: --on-conflict exige abort, keep ou backup." >&2
                    usage 1
                fi
                ON_CONFLICT="$2"
                shift 2
            else
                ON_CONFLICT="${1#--on-conflict=}"
                shift
            fi
            ON_CONFLICT="$(printf '%s' "$ON_CONFLICT" | tr '[:upper:]' '[:lower:]')"
            case "$ON_CONFLICT" in
                abort|keep|backup) ;;
                *)
                    echo "Erro: valor inválido para --on-conflict: '$ON_CONFLICT' (use abort, keep ou backup)." >&2
                    usage 1
                    ;;
            esac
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

if [ "$UNINSTALL" = true ] && [ -n "$ON_CONFLICT" ]; then
    echo "Erro: --on-conflict não pode ser combinado com --uninstall." >&2
    usage 1
fi

HOME_DIR="$(cd "$HOME" && pwd -P)"

# Lexically normalize an absolute path: collapse //, . and .. without following
# links (so link targets can still be refused afterwards).
normalize_path() {
    local part parts=() out=()
    IFS=/ read -ra parts <<< "$1"
    if [ "${#parts[@]}" -gt 0 ]; then
        for part in "${parts[@]}"; do
            case "$part" in
                ""|.) ;;
                ..) if [ "${#out[@]}" -gt 0 ]; then out=("${out[@]:0:${#out[@]}-1}"); fi ;;
                *) out+=("$part") ;;
            esac
        done
    fi
    local IFS=/
    printf '/%s\n' "${out[*]-}"
}

# Normalize TARGET once: expand ~ (only "~" and "~/..."), make absolute, collapse.
if [ -n "$TARGET" ]; then
    case "$TARGET" in
        "~") TARGET="$HOME_DIR" ;;
        "~/"*) TARGET="$HOME_DIR/${TARGET#\~/}" ;;
    esac
    case "$TARGET" in
        /*) ;;
        *) TARGET="$(pwd)/$TARGET" ;;
    esac
    TARGET="$(normalize_path "$TARGET")"
    if [ "$TARGET" = "$HOME_DIR" ] || [ "$TARGET" = "$(normalize_path "$HOME")" ] \
        || { [ -d "$TARGET" ] && [ ! -L "$TARGET" ] && [ "$TARGET" -ef "$HOME_DIR" ]; }; then
        IS_GLOBAL=true
    fi
elif [ "$IS_GLOBAL" = true ]; then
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

if check_chain_for_symlinks "$TARGET"; then
    echo "Erro: o destino ou um de seus pais é link simbólico: $TARGET" >&2
    exit 1
fi

dest_for() {
    # $1 = payload dir, $2 = source file; prints destination path
    local payload="$1" source_file="$2" source_rel first_part
    source_rel="${source_file#$payload/}"
    first_part="${source_rel%%/*}"
    if [ "$IS_GLOBAL" = true ] && [ -n "$TOOL_DOT_DIR" ] && [[ "$first_part" != .* ]]; then
        printf '%s\n' "$TARGET/$TOOL_DOT_DIR/$source_rel"
    else
        printf '%s\n' "$TARGET/$source_rel"
    fi
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

if [ "$UNINSTALL" = true ]; then
    LEGACY_FILE="$SCRIPT_DIR/legacy-hashes.sha256"
    REMOVE=()
    KEPT=()
    for payload in "${PAYLOAD_DIRS[@]}"; do
        while IFS= read -r -d '' source_file; do
            [ -f "$source_file" ] && [ ! -L "$source_file" ] || continue
            dest="$(dest_for "$payload" "$source_file")"
            if [ ! -e "$dest" ] && [ ! -L "$dest" ]; then
                continue
            fi
            if check_chain_for_symlinks "$dest"; then
                KEPT+=("PRESERVAR (link simbólico) $dest")
                continue
            fi
            if [ ! -f "$dest" ]; then
                KEPT+=("PRESERVAR (não é arquivo regular) $dest")
                continue
            fi
            if cmp -s "$source_file" "$dest"; then
                REMOVE+=("$dest")
                continue
            fi
            rel="${source_file#$PACKAGE_DIR/}"
            if [ -f "$LEGACY_FILE" ] && grep -qxF "$(sha256_of "$dest")  $rel" "$LEGACY_FILE"; then
                REMOVE+=("$dest")
            else
                KEPT+=("PRESERVAR (modificado) $dest")
            fi
        done < <(find "$payload" \( -type f -o -type l \) -print0 | sort -z)
    done

    if [ "${#REMOVE[@]}" -gt 0 ]; then
        for f in "${REMOVE[@]}"; do echo "REMOVER $f"; done
    fi
    if [ "${#KEPT[@]}" -gt 0 ]; then
        for k in "${KEPT[@]}"; do echo "$k"; done
    fi

    if [ "$APPLY" = false ]; then
        echo "Auditoria de remoção: ${#REMOVE[@]} arquivo(s) a remover, ${#KEPT[@]} preservado(s); nenhuma alteração."
        exit 0
    fi

    for f in ${REMOVE[@]+"${REMOVE[@]}"}; do
        rm -f -- "$f"
        # Remove diretórios que ficaram vazios, sem subir além do destino
        d="$(dirname "$f")"
        while [ "$d" != "$TARGET" ] && [ "${d#"$TARGET"/}" != "$d" ]; do
            rmdir -- "$d" 2>/dev/null || break
            d="$(dirname "$d")"
        done
    done
    echo "Removidos ${#REMOVE[@]} arquivo(s); ${#KEPT[@]} preservado(s) para revisão manual."
    exit 0
fi

ERRORS=()
PENDING_SOURCES=()
PENDING_DESTS=()
PENDING_HASHES=()   # não vazio: destino existente a mover para backup
KEPT_COUNT=0
CONFLICT_ERRORS=0
STICKY=""

INTERACTIVE=false
if [ -z "$ON_CONFLICT" ] && [ "$APPLY" = true ] && [ -t 0 ] && [ -t 1 ]; then
    INTERACTIVE=true
    exec 3<&0   # o laço de varredura redireciona stdin; as respostas vêm do fd 3
fi

# Prints keep|backup|abort for a conflicting regular file.
ask_conflict() {
    local src="$1" dest="$2" ans
    if [ -n "$ON_CONFLICT" ]; then CHOICE="$ON_CONFLICT"; return 0; fi
    if [ "$INTERACTIVE" = false ]; then CHOICE=abort; return 0; fi
    if [ -n "$STICKY" ]; then CHOICE="$STICKY"; return 0; fi
    echo "Conflito: $dest"
    while true; do
        echo "[m] manter existente  [b] substituir com backup  [d] mostrar diff  [a] abortar   (M/B = aplicar a todos os restantes)"
        printf '> '
        if ! IFS= read -r ans <&3; then CHOICE=abort; STICKY=abort; return 0; fi
        ans="${ans#"${ans%%[![:space:]]*}"}"
        ans="${ans%"${ans##*[![:space:]]}"}"
        case "$ans" in
            m) CHOICE=keep; return 0 ;;
            b) CHOICE=backup; return 0 ;;
            M) CHOICE=keep; STICKY=keep; return 0 ;;
            B) CHOICE=backup; STICKY=backup; return 0 ;;
            a|A) CHOICE=abort; STICKY=abort; return 0 ;;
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

for payload in "${PAYLOAD_DIRS[@]}"; do
    [ -d "$payload" ] || { echo "Pacote opcional não encontrado: $payload" >&2; exit 1; }

    # Find all files recursively in deterministic sorted order
    while IFS= read -r -d '' source_file; do
        if [ -L "$source_file" ]; then
            ERRORS+=("Link no pacote: $source_file")
            continue
        fi
        if [ ! -f "$source_file" ]; then
            continue
        fi

        dest="$(dest_for "$payload" "$source_file")"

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
                ask_conflict "$source_file" "$dest"
                case "$CHOICE" in
                    keep)
                        KEPT_COUNT=$((KEPT_COUNT + 1))
                        echo "MANTER (conflito; existente preservado) $dest"
                        ;;
                    backup)
                        PENDING_SOURCES+=("$source_file")
                        PENDING_DESTS+=("$dest")
                        PENDING_HASHES+=("$(sha256_of "$dest")")
                        echo "SUBSTITUIR (backup em $dest.bak-<data>) $dest"
                        ;;
                    *)
                        CONFLICT_ERRORS=$((CONFLICT_ERRORS + 1))
                        ERRORS+=("Conflito (conteúdo diferente): $dest")
                        ;;
                esac
            fi
        else
            PENDING_SOURCES+=("$source_file")
            PENDING_DESTS+=("$dest")
            PENDING_HASHES+=("")
            echo "CRIAR $dest"
        fi
    done < <(find "$payload" \( -type f -o -type l \) -print0 | sort -z)
done

if [ "${#ERRORS[@]}" -gt 0 ]; then
    for err in "${ERRORS[@]}"; do
        echo "$err"
    done
    if [ "$CONFLICT_ERRORS" -gt 0 ]; then
        if [ "$ON_CONFLICT" = abort ]; then
            echo "Para resolver: use --on-conflict=keep|backup."
        else
            echo "Para resolver: rode com --apply em um terminal interativo, ou use --on-conflict=keep|backup."
        fi
    fi
    exit 1
fi

if [ "$APPLY" = false ]; then
    echo "Auditoria: ${#PENDING_SOURCES[@]} arquivo(s) a gravar, $KEPT_COUNT mantido(s) em conflito; nenhuma alteração."
    exit 0
fi

# Apply changes with verification
BACKUPS=()
STAMP="$(date +%Y%m%d%H%M%S)"
print_backups() {
    local b
    for b in ${BACKUPS[@]+"${BACKUPS[@]}"}; do echo "Backup: $b"; done
}
trap print_backups EXIT
for i in "${!PENDING_SOURCES[@]}"; do
    src="${PENDING_SOURCES[$i]}"
    dest="${PENDING_DESTS[$i]}"

    if check_chain_for_symlinks "$dest"; then
        echo "Destino tornou-se link; instalação interrompida: $dest" >&2
        exit 1
    fi

    if [ -n "${PENDING_HASHES[$i]}" ]; then
        if [ -L "$dest" ] || [ ! -f "$dest" ] || [ "$(sha256_of "$dest")" != "${PENDING_HASHES[$i]}" ]; then
            if [ "${#BACKUPS[@]}" -gt 0 ]; then
                echo "Falha: $dest mudou após a auditoria; este arquivo não foi sobrescrito." >&2
            else
                echo "Falha: $dest mudou após a auditoria; nada foi sobrescrito." >&2
            fi
            exit 1
        fi
        bak="$dest.bak-$STAMP"
        n=0
        while [ -e "$bak" ] || [ -L "$bak" ]; do
            n=$((n + 1))
            bak="$dest.bak-$STAMP-$n"
        done
        mv -n -- "$dest" "$bak"
        if [ ! -f "$bak" ] || [ -e "$dest" ] || [ -L "$dest" ]; then
            echo "Falha ao mover $dest para backup; instalação interrompida." >&2
            exit 1
        fi
        BACKUPS+=("$bak")
    fi

    dest_dir="$(dirname "$dest")"
    mkdir -p "$dest_dir"

    # Exclusive create: noclobber makes the redirect fail (O_EXCL) if dest exists
    if ! ( set -C; cat -- "$src" > "$dest" ); then
        if [ -n "${PENDING_HASHES[$i]}" ]; then
            # shortcut: só restaura se o destino não existe; um destino parcial nosso fica, com o original em $bak
            if [ ! -e "$dest" ] && [ ! -L "$dest" ] && mv -n -- "$bak" "$dest" && [ -f "$dest" ] && [ ! -e "$bak" ]; then
                unset 'BACKUPS[${#BACKUPS[@]}-1]'
                echo "Falha ao criar arquivo; original restaurado: $dest" >&2
            else
                echo "Falha ao criar arquivo: $dest; original preservado em $bak" >&2
            fi
        else
            echo "Falha ao criar arquivo (conflito criado após a auditoria ou erro de gravação); nada foi sobrescrito: $dest" >&2
        fi
        exit 1
    fi
done

msg="Instalados ${#PENDING_SOURCES[@]} arquivo(s)"
if [ "$KEPT_COUNT" -gt 0 ] || [ "${#BACKUPS[@]}" -gt 0 ]; then
    msg="$msg; $KEPT_COUNT mantido(s) em conflito; ${#BACKUPS[@]} substituído(s) com backup."
else
    msg="$msg."
fi
if [ "${#BACKUPS[@]}" -eq 0 ]; then
    msg="$msg Configurações existentes preservadas."
fi
echo "$msg"
