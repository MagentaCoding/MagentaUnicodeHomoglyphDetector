
#!/usr/bin/env bash

# MagentaUnicodeHomoglyphDetector
# Linux-only Unicode homoglyph detection
# Copyright (c) 2026 MagentaCoding
# BSD 2-Clause License

set -euo pipefail

# --------------------------------------------------
# Platform checks
# --------------------------------------------------

if [[ "$(uname -s)" == "Darwin" ]]; then
    printf 'ERROR: macOS is intentionally unsupported.\n' >&2
    exit 2
fi

if (( BASH_VERSINFO[0] < 5 )); then
    printf 'ERROR: Bash 5.0 or newer is required.\n' >&2
    exit 2
fi

if [[ ! "$LC_ALL" =~ UTF-8 ]] && [[ ! "${LANG:-}" =~ UTF-8 ]]; then
    if locale -a 2>/dev/null | grep -qi 'C\.utf8'; then
        export LC_ALL=C.UTF-8
    else
        printf 'ERROR: A UTF-8 locale is required.\n' >&2
        exit 2
    fi
fi

# --------------------------------------------------
# Configuration
# --------------------------------------------------

readonly VERSION="0.1.0"
readonly PROJECT="MagentaUnicodeHomoglyphDetector"

declare -A HOMOGLYPHS=(
    ["а"]="a"
    ["е"]="e"
    ["о"]="o"
    ["р"]="p"
    ["с"]="c"
    ["х"]="x"
    ["у"]="y"
    ["і"]="i"
    ["ј"]="j"
    ["ӏ"]="l"
)

# You have to see COLORS
if [[ -t 1 ]]; then
    readonly RED='\033[0;31m'
    readonly GREEN='\033[0;32m'
    readonly YELLOW='\033[0;33m'
    readonly CYAN='\033[0;36m'
    readonly RESET='\033[0m'
else
    readonly RED=''
    readonly GREEN=''
    readonly YELLOW=''
    readonly CYAN=''
    readonly RESET=''
fi

# Willste hilfe? Krigste nicht
usage() {
    cat <<EOF
$PROJECT v$VERSION

Usage:
  $0 [OPTIONS] TEXT

Options:
  -f, --file FILE    Read input from a file
  -h, --help         Display this help
  -v, --version      Display version

Examples:
  $0 'раypal'
  $0 --file message.txt

Supported platform:
  Linux (Bash 5+)

Unsupported:
  macOS (intentionally)
EOF
}

# Das richtige "argumentieren" ist wichtig du hurensohn. spaß.
INPUT=""

while (($#)); do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;

        -v|--version)
            printf '%s v%s\n' "$PROJECT" "$VERSION"
            exit 0
            ;;

        -f|--file)
            if (($# < 2)); then
                printf '%bERROR: Missing file argument.%b\n' \
                    "$RED" "$RESET" >&2
                exit 1
            fi

            if [[ ! -f "$2" || ! -r "$2" ]]; then
                printf '%bERROR: Cannot read file: %s%b\n' \
                    "$RED" "$2" "$RESET" >&2
                exit 1
            fi

            INPUT="$(< "$2")"
            shift 2
            ;;

        --)
            shift
            INPUT="$*"
            break
            ;;

        -*)
            printf '%bERROR: Unknown option: %s%b\n' \
                "$RED" "$1" "$RESET" >&2
            exit 1
            ;;

        *)
            if [[ -n "$INPUT" ]]; then
                INPUT+=" "
            fi
            INPUT+="$1"
            shift
            ;;
    esac
done

if [[ -z "$INPUT" ]]; then
    printf '%bERROR: No input provided.%b\n' \
        "$RED" "$RESET" >&2
    usage >&2
    exit 1
fi

# DETECTION!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
printf '%b%s v%s%b\n' "$CYAN" "$PROJECT" "$VERSION" "$RESET"
printf '%bScanning input...%b\n\n' "$CYAN" "$RESET"

TOTAL=0
LINE_NUMBER=0

while IFS= read -r LINE || [[ -n "$LINE" ]]; do
    ((LINE_NUMBER += 1))
    COLUMN=0

    for ((i = 0; i < ${#LINE}; i++)); do
        CHAR="${LINE:i:1}"
        ((COLUMN += 1))

        if [[ -v 'HOMOGLYPHS[$CHAR]' ]]; then
            LATIN="${HOMOGLYPHS[$CHAR]}"

            printf -v CODEPOINT '%04X' "'$CHAR"

            printf '%b[WARNING]%b ' "$YELLOW" "$RESET"
            printf 'Character: %s | ' "$CHAR"
            printf 'Latin lookalike: %s | ' "$LATIN"
            printf 'Unicode: U+%s | ' "$CODEPOINT"
            printf 'Line: %d | Column: %d\n' \
                "$LINE_NUMBER" "$COLUMN"

            ((TOTAL += 1))
        fi
    done

done <<< "$INPUT"

# Eine Summary, höhöhö
printf '\n'

if (( TOTAL == 0 )); then
    printf '%bNo configured homoglyphs found.%b\n' \
        "$GREEN" "$RESET"
else
    printf '%bFound %d configured homoglyph(s).%b\n' \
        "$RED" "$TOTAL" "$RESET"
fi

exit 0
