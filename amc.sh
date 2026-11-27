#!/usr/bin/env bash
# =====================================================================
#  amc.sh — run Auto Multiple Choice (AMC) from the command line,
#  from a LaTeX source file (e.g. qcm_nmt.tex).
#
#  BEFORE THE EXAM
#    ./amc.sh prepare qcm_nmt.tex [--copies N] [--versions K]
#        --copies N    number of copies to print
#        --versions K  number of different versions (A, B, C..., max 26);
#                      0 = every copy is different
#        Without these options, the values written in the .tex
#        (\nbcopies, \nbversions) are used.
#        -> work/subject.pdf        all copies, to print (recto-verso)
#           work/print/copy-*.pdf   the same, one PDF per copy
#           work/answers.pdf        answer key (one corrected copy)
#           work/answers-versions/  one corrected copy per version
#                                   (if \nbversions > 0 in the .tex)
#           work/versions.csv       which version each copy number is
#
#  AFTER THE EXAM (scan the copies: PDF, 300 dpi, black & white is fine)
#    ./amc.sh correct qcm_nmt.tex scans1.pdf [scans2.pdf ...]
#        -> work/marks.csv          one line per copy: copy number + mark
#           work/annotated/         one annotated PDF per copy
#
#  Re-run "prepare" every time you change the .tex BEFORE printing.
#  Never re-run "prepare" between printing and correcting: the copies
#  would no longer match the scans. (The random seed in the .tex,
#  \AMCrandomseed, makes the shuffling reproducible anyway.)
#
#  Requirements: Linux or macOS (on Windows: WSL), with the
#  auto-multiple-choice package and a LaTeX distribution
#  (Ubuntu/Debian: sudo apt install auto-multiple-choice).
#
#  Options you can change through environment variables:
#    WORK=dir           working folder (default: ./work)
#    NOTE_MAX=20        mark out of ... (default 20)
#    GRAIN=0.25         marks are rounded to this step (default 0.25)
#    THRESHOLD=0.15     darkness above which a box counts as ticked
#                       (AMC default 0.15; raise it if light marks or
#                       white-out traces are read as ticks)
# =====================================================================
set -euo pipefail

usage() { sed -n '2,/^set -euo/p' "$0" | grep '^#' | sed 's/^# \{0,1\}//'; exit 1; }

[ $# -ge 2 ] || usage
CMD=$1; TEX=$(realpath "$2"); shift 2
[ -f "$TEX" ] || { echo "Source file not found: $TEX"; exit 1; }

COPIES=""; VERSIONS=""
if [ "$CMD" = prepare ]; then
    while [ $# -gt 0 ]; do
        case "$1" in
            -c|--copies)   COPIES=${2:-};   shift 2 ;;
            -v|--versions) VERSIONS=${2:-}; shift 2 ;;
            *) echo "Unknown option: $1"; usage ;;
        esac
    done
    [[ -z "$COPIES"   || "$COPIES"   =~ ^[1-9][0-9]*$ ]] || { echo "--copies must be a positive number"; exit 1; }
    [[ -z "$VERSIONS" || "$VERSIONS" =~ ^[0-9]+$ ]] && [ "${VERSIONS:-0}" -le 26 ] \
        || { echo "--versions must be a number between 0 and 26"; exit 1; }
fi

WORK=$(realpath -m "${WORK:-./work}")
NOTE_MAX=${NOTE_MAX:-20}
GRAIN=${GRAIN:-0.25}
THRESHOLD=${THRESHOLD:-0.15}
DATA="$WORK/data"
AMC="auto-multiple-choice"

mkdir -p "$WORK" "$DATA"

prepare() {
    # The .tex is not modified: a small wrapper sets the number of copies
    # and versions (if given), then loads it.
    SRC="$WORK/source.tex"
    {
        [ -n "$COPIES" ]   && echo "\\def\\nbcopies{$COPIES}"
        [ -n "$VERSIONS" ] && echo "\\def\\nbversions{$VERSIONS}"
        echo "\\input{$TEX}"
    } > "$SRC"

    echo "== 1/5 Compiling subject and answer key"
    $AMC prepare --mode s --with pdflatex --filter latex \
        --prefix "$WORK/" --data "$DATA" \
        --out-sujet "$WORK/subject.pdf" \
        --out-corrige "$WORK/answers.pdf" \
        --out-calage "$WORK/calage.xy" \
        "$SRC" > "$WORK/prepare.log" 2>&1 \
        || { echo "LaTeX error, see $WORK/prepare.log"; tail -30 "$WORK/prepare.log"; exit 1; }

    echo "== 2/5 Reading the scoring strategy"
    $AMC prepare --mode b --with pdflatex --filter latex \
        --prefix "$WORK/" --data "$DATA" "$SRC" >> "$WORK/prepare.log" 2>&1

    echo "== 3/5 Recording the layout of every page (needed to read the scans)"
    $AMC meptex --src "$WORK/calage.xy" --data "$DATA" >> "$WORK/prepare.log" 2>&1

    echo "== 4/5 Splitting the subject into one PDF per copy"
    rm -rf "$WORK/print"; mkdir -p "$WORK/print"
    $AMC imprime --methode file --data "$DATA" --sujet "$WORK/subject.pdf" \
        --output "$WORK/print/copy-%e.pdf" >> "$WORK/prepare.log" 2>&1

    # number of versions: --versions, or \nbversions in the .tex
    K=${VERSIONS:-$(sed -n 's/^[[:space:]]*\\\(provide\|new\)command{\\nbversions}{\([0-9]*\)}.*/\2/p' "$TEX" | head -1)}
    K=${K:-0}
    rm -rf "$WORK/answers-versions"
    if [ "$K" -gt 0 ]; then
        echo "== 5/5 One corrected copy per version ($K versions)"
        $AMC prepare --mode k --with pdflatex --filter latex \
            --prefix "$WORK/" --data "$DATA" \
            --out-corrige-indiv "$WORK/answers-all.pdf" \
            "$SRC" >> "$WORK/prepare.log" 2>&1
        mkdir -p "$WORK/answers-versions" "$WORK/tmp-answers"
        $AMC imprime --methode file --data "$DATA" --sujet "$WORK/answers-all.pdf" \
            --output "$WORK/tmp-answers/copy-%e.pdf" >> "$WORK/prepare.log" 2>&1
        echo "copy,version" > "$WORK/versions.csv"
        LETTERS=ABCDEFGHIJKLMNOPQRSTUVWXYZ
        for f in "$WORK"/print/copy-*.pdf; do
            c=$(basename "$f" .pdf); c=$((10#${c#copy-}))
            L=${LETTERS:$(( (c - 1) % K )):1}
            echo "$c,$L" >> "$WORK/versions.csv"
            if [ "$c" -le "$K" ]; then
                cp "$WORK/tmp-answers/$(basename "$f")" "$WORK/answers-versions/version-$L.pdf"
            fi
        done
        rm -rf "$WORK/tmp-answers" "$WORK/answers-all.pdf"
    else
        echo "== 5/5 (no versions: every copy is different)"
    fi

    n=$(ls "$WORK/print" | wc -l)
    echo
    echo "Done: $n copies."
    echo "  Print:      $WORK/subject.pdf  (recto-verso)"
    echo "  Answer key: $WORK/answers.pdf"
    if [ "$K" -gt 0 ]; then
        echo "  $K versions: one answer key per version in $WORK/answers-versions/,"
        echo "  copy -> version list in $WORK/versions.csv"
    fi
}

correct() {
    [ $# -ge 1 ] || { echo "Give the scanned PDF file(s)."; exit 1; }
    [ -f "$DATA/layout.sqlite" ] || { echo "Run '$0 prepare $TEX' first."; exit 1; }

    echo "== 1/5 Extracting the scanned pages"
    rm -rf "$WORK/scans" "$WORK/cr"; mkdir -p "$WORK/scans" "$WORK/cr/corrections/jpg" "$WORK/cr/corrections/pdf"
    LIST="$WORK/scans.txt"; : > "$LIST"
    for f in "$@"; do realpath "$f" >> "$LIST"; done
    $AMC getimages --copy-to "$WORK/scans" --list "$LIST" > "$WORK/correct.log" 2>&1

    echo "== 2/5 Reading the boxes"
    $AMC analyse --projet "$WORK" --data "$DATA" --cr "$WORK/cr" \
        --liste-fichiers "$LIST" >> "$WORK/correct.log" 2>&1 \
        || { echo "Scan analysis failed, see $WORK/correct.log"; exit 1; }

    echo "== 3/5 Computing the marks"
    $AMC note --data "$DATA" --seuil "$THRESHOLD" \
        --notemax "$NOTE_MAX" --grain "$GRAIN" --arrondi normal \
        >> "$WORK/correct.log" 2>&1

    echo "== 4/5 Exporting the marks"
    $AMC export --module CSV --data "$DATA" --output "$WORK/marks.csv" \
        >> "$WORK/correct.log" 2>&1

    echo "== 5/5 Annotating the copies"
    rm -rf "$WORK/annotated"; mkdir -p "$WORK/annotated"
    $AMC annotate --project "$WORK" --projects-dir "$(dirname "$WORK")" \
        --data "$DATA" --cr "$WORK/cr" --subject "$WORK/subject.pdf" \
        --pdf-dir "$WORK/annotated" --filename-model "copy-(N)" \
        --verdict "Mark: %s/%m (total score: %S/%M)" \
        >> "$WORK/correct.log" 2>&1 || echo "  (annotation failed, see $WORK/correct.log)"

    echo
    echo "Done."
    echo "  Marks:           $WORK/marks.csv"
    echo "  Annotated copies: $WORK/annotated/"
    echo "Students wrote their name by hand: open the annotated copies (or the"
    echo "AMC graphical interface, 'Data capture' > 'Manual association') to"
    echo "match each copy number with a student."
}

case "$CMD" in
    prepare) prepare ;;
    correct) correct "$@" ;;
    *) usage ;;
esac
