#!/usr/bin/env bash
# **************************************************************************** #
#  mini_rush02 - a mini-moulinette style tester for C Piscine Rush02           #
#                                                                              #
#  Usage:  bash mini_rush02.sh [options] [path/to/ex00]                        #
#                                                                              #
#  Options:                                                                    #
#    -b, --bonus        enable every bonus test (syntax + stdin)               #
#    -s, --syntax       bonus: "-", "," and "and" in the output                #
#    -i, --stdin        bonus: read numbers from stdin when number is "-"      #
#    -l, --lang FILE    bonus: run with a translated dictionary FILE           #
#        --no-norm      skip norminette                                        #
#        --no-leaks     skip valgrind / leaks                                  #
#        --no-funcs     skip the forbidden-function check                      #
#        --no-strike    skip the malloc strike (malloc returns NULL) tests     #
#        --keep         don't run `make fclean` at the end                     #
#    -v, --verbose      print every test, not only failures                   #
#    -h, --help         show this help                                         #
# **************************************************************************** #

# ============================ DEFAULT TOGGLES ============================== #
# Flip these to 1 if you always want them on, the flags above override them.
BONUS_SYNTAX=0
BONUS_STDIN=0
BONUS_LANG=""
CHECK_NORM=1
CHECK_LEAKS=1
CHECK_FUNCS=1
CHECK_STRIKE=1
KEEP_BUILD=0
VERBOSE=0
TIMEOUT_SEC=5
NAME="rush-02"
ALLOWED_FUNCS="write malloc free open read close"
# =========================================================================== #

if [ -t 1 ]; then
	R=$'\033[31m'; G=$'\033[32m'; Y=$'\033[33m'; B=$'\033[34m'
	C=$'\033[36m'; BOLD=$'\033[1m'; D=$'\033[0m'
else
	R=""; G=""; Y=""; B=""; C=""; BOLD=""; D=""
fi

usage() { sed -n '4,19p' "$0" | sed 's/^#  \{0,1\}//; s/ *#$//'; exit 0; }

DIR="."
while [ $# -gt 0 ]; do
	case "$1" in
		-b|--bonus)   BONUS_SYNTAX=1; BONUS_STDIN=1 ;;
		-s|--syntax)  BONUS_SYNTAX=1 ;;
		-i|--stdin)   BONUS_STDIN=1 ;;
		-l|--lang)    shift; BONUS_LANG="$1" ;;
		--no-norm)    CHECK_NORM=0 ;;
		--no-leaks)   CHECK_LEAKS=0 ;;
		--no-funcs)   CHECK_FUNCS=0 ;;
		--no-strike)  CHECK_STRIKE=0 ;;
		--keep)       KEEP_BUILD=1 ;;
		-v|--verbose) VERBOSE=1 ;;
		-h|--help)    usage ;;
		-*)           echo "Unknown option: $1 (try -h)"; exit 2 ;;
		*)            DIR="$1" ;;
	esac
	shift
done

if [ -n "$BONUS_LANG" ]; then
	case "$BONUS_LANG" in /*) ;; *) BONUS_LANG="$PWD/$BONUS_LANG" ;; esac
	[ -f "$BONUS_LANG" ] || { echo "${R}Language dict not found: $BONUS_LANG${D}"; exit 2; }
fi
cd "$DIR" 2>/dev/null || { echo "${R}Cannot cd into $DIR${D}"; exit 2; }

# Test files live in /tmp/mini_rush02 and are kept, so you can re-run any
# failing command yourself (copy it from the output).
TMP="${TMPDIR:-/tmp}"; TMP="${TMP%/}/mini_rush02"
rm -rf "$TMP" && mkdir -p "$TMP" || { echo "Cannot create $TMP"; exit 2; }
TRACE="$TMP/trace.txt"
: > "$TRACE"

OS="$(uname -s)"
BIN="./$NAME"
TO=""
if command -v timeout >/dev/null 2>&1; then TO="timeout $TIMEOUT_SEC"
elif command -v gtimeout >/dev/null 2>&1; then TO="gtimeout $TIMEOUT_SEC"; fi

PASS=0; FAIL=0; WARN=0
SECTION_LOG="$TMP/section.log"
STDIN_FILE="/dev/null"

# ------------------------------------------------------------------ helpers #

zeros() { printf "%0${1}d" 0; }

# Turns bonus syntax back into plain words so both styles can be compared.
normalize() {
	sed -e 's/-/ /g' -e 's/,/ /g' -e 's/ and / /g' -e 's/  */ /g' \
		-e 's/^ //' -e 's/ $//'
}

section() {
	printf "\n${BOLD}${B}== %s ==${D}\n" "$1"
	printf "\n==================== %s ====================\n" "$1" >> "$TRACE"
	: > "$SECTION_LOG"
	COL=0
}

end_section() {
	[ "$VERBOSE" -eq 0 ] && [ "$COL" -gt 0 ] && printf "\n"
	if [ -s "$SECTION_LOG" ]; then
		cat "$SECTION_LOG"
		cat "$SECTION_LOG" | sed 's/\x1b\[[0-9;]*m//g' >> "$TRACE"
	fi
}

# record STATUS LABEL [DETAILS]
record() {
	local status="$1" label="$2" details="$3" mark color
	case "$status" in
		OK)   PASS=$((PASS + 1)); mark="."; color="$G" ;;
		KO)   FAIL=$((FAIL + 1)); mark="K"; color="$R" ;;
		WARN) WARN=$((WARN + 1)); mark="W"; color="$Y" ;;
	esac
	if [ "$VERBOSE" -eq 1 ]; then
		printf "  %s%-4s%s %s\n" "$color" "$status" "$D" "$label"
	else
		printf "%s%s%s" "$color" "$mark" "$D"
		COL=$((COL + 1))
		[ "$COL" -ge 60 ] && { printf "\n"; COL=0; }
	fi
	if [ "$status" != "OK" ]; then
		{
			printf "  %s[%s]%s %s\n" "$color" "$status" "$D" "$label"
			[ -n "$details" ] && printf "%s\n" "$details" | sed 's/^/      /'
		} >> "$SECTION_LOG"
	fi
}

# Show a command the way you'd type it, with temp paths shortened.
show_cmd() {
	local s="$BIN" a
	for a in "$@"; do
		if [ -z "$a" ]; then s="$s \"\""
		elif [[ "$a" =~ [[:space:]] ]]; then s="$s \"$a\""
		elif [ "${#a}" -gt 45 ]; then s="$s ${a:0:20}...(${#a} chars)"
		else s="$s $a"; fi
	done
	[ "$STDIN_FILE" != "/dev/null" ] && s="printf '$(tr '\n' '|' < "$STDIN_FILE" | sed 's/|/\\n/g')' | $s"
	printf "%s" "$s"
}

run_prog() {
	{ $TO "$BIN" "$@" < "$STDIN_FILE" > "$TMP/out" 2> "$TMP/err"; RC=$?; } 2>/dev/null
}

crash_reason() {
	if [ "$RC" -eq 124 ] && [ -n "$TO" ]; then echo "TIMEOUT (> ${TIMEOUT_SEC}s, infinite loop?)"
	elif [ "$RC" -ge 128 ]; then
		case $((RC - 128)) in
			11) echo "SEGFAULT" ;; 6) echo "ABORT (double free?)" ;;
			10) echo "BUS ERROR" ;; 8) echo "FLOATING POINT EXCEPTION" ;;
			*)  echo "KILLED BY SIGNAL $((RC - 128))" ;;
		esac
	fi
}

# expect LEVEL "alt1|alt2" LABEL -- args...
#   LEVEL: strict -> mismatch is KO, soft -> mismatch is WARN (crash is always KO)
#   Output is compared after normalize() when the syntax bonus is on.
expect() {
	local level="$1" alts="$2" label="$3" got exp alt ok=0 crash details
	shift 4
	run_prog "$@"
	crash="$(crash_reason)"
	if [ -n "$crash" ]; then
		record KO "$label" "$(show_cmd "$@")
-> $crash"
		return
	fi
	got="$(cat -e "$TMP/out")"
	ALTS=(); rest="$alts|"
	while [ -n "$rest" ]; do ALTS+=("${rest%%|*}"); rest="${rest#*|}"; done
	for alt in "${ALTS[@]}"; do
		if [ -z "$alt" ]; then
			[ ! -s "$TMP/out" ] && ok=1
		elif [ "$BONUS_SYNTAX" -eq 1 ]; then
			[ "$(normalize < "$TMP/out")" = "$(printf '%s' "$alt" | normalize)" ] \
				&& [ "$(tail -c1 "$TMP/out" | od -An -c | tr -d ' ')" = '\n' ] && ok=1
		else
			exp="$(printf '%s\n' "$alt" | cat -e)"
			[ "$got" = "$exp" ] && ok=1
		fi
		[ "$ok" -eq 1 ] && break
	done
	if [ "$ok" -eq 1 ]; then
		record OK "$label"
	else
		exp="$(printf '%s\n' "${ALTS[0]}" | cat -e)"
		[ -z "${ALTS[0]}" ] && exp="<nothing>"
		[ "${#ALTS[@]}" -gt 1 ] && exp="$exp   (or: ${ALTS[1]:-<nothing>})"
		details="$(show_cmd "$@")
expected: $exp
got:      ${got:-<nothing>}"
		[ -s "$TMP/err" ] && details="$details
stderr:   $(head -c 200 "$TMP/err")"
		if [ "$level" = "strict" ]; then record KO "$label" "$details"
		else record WARN "$label" "$details"; fi
	fi
}

ok()   { local e="$1"; shift; expect strict "$e" "$1 -> $e" -- "$REF" "$1"; }
err()  { expect strict "Error" "\"$1\" -> Error" -- "$REF" "$1"; }

# ======================================================== reference dict == #

REF="$TMP/ref.dict"
cat > "$REF" << 'EOF'
0: zero
1: one
2: two
3: three
4: four
5: five
6: six
7: seven
8: eight
9: nine
10: ten
11: eleven
12: twelve
13: thirteen
14: fourteen
15: fifteen
16: sixteen
17: seventeen
18: eighteen
19: nineteen
20: twenty
30: thirty
40: forty
50: fifty
60: sixty
70: seventy
80: eighty
90: ninety
100: hundred
1000: thousand
1000000: million
1000000000: billion
1000000000000: trillion
1000000000000000: quadrillion
1000000000000000000: quintillion
1000000000000000000000: sextillion
1000000000000000000000000: septillion
1000000000000000000000000000: octillion
1000000000000000000000000000000: nonillion
1000000000000000000000000000000000: decillion
1000000000000000000000000000000000000: undecillion
EOF

# ================================================================= banner == #

printf "${BOLD}${C}"
cat << 'EOF'
           _       _                       _      ___ ____
 _ __ ___ (_)_ __ (_)    _ __ _   _ ___| |__  / _ \___ \
| '_ ` _ \| | '_ \| |   | '__| | | / __| '_ \| | | |__) |
| | | | | | | | | | |   | |  | |_| \__ \ | | | |_| / __/
|_| |_| |_|_|_| |_|_|   |_|   \__,_|___/_| |_|\___/_____|
EOF
printf "${D}"
on() { [ "$1" = "1" ] || [ -n "$1" -a "$1" != "0" ] && printf "${G}ON${D}" || printf "${R}off${D}"; }
printf "  dir: %s\n" "$PWD"
printf "  bonus syntax: %s   bonus stdin: %s   bonus lang: %s\n" \
	"$(on $BONUS_SYNTAX)" "$(on $BONUS_STDIN)" \
	"$([ -n "$BONUS_LANG" ] && printf "${G}%s${D}" "$(basename "$BONUS_LANG")" || printf "${R}off${D}")"
printf "  norm: %s   leaks: %s   funcs: %s   malloc strike: %s\n" "$(on $CHECK_NORM)" "$(on $CHECK_LEAKS)" "$(on $CHECK_FUNCS)" "$(on $CHECK_STRIKE)"

# ================================================================== NORM == #

section "Norminette"
if [ "$CHECK_NORM" -eq 0 ]; then
	echo "  skipped (--no-norm)"
elif ! command -v norminette >/dev/null 2>&1; then
	record WARN "norminette not installed, norm NOT checked"
else
	NORM_OUT="$(norminette . 2>&1)"
	BAD="$(printf '%s\n' "$NORM_OUT" | grep -E ': Error!?$' )"
	if [ -z "$BAD" ]; then
		record OK "norminette"
	else
		record KO "norminette (a norm error = 0 for the whole rush)" \
			"$(printf '%s\n' "$NORM_OUT" | grep -vE ': OK!$' | head -40)"
	fi
fi
end_section

# ============================================================== MAKEFILE == #

section "Makefile"
if [ ! -f Makefile ]; then
	record KO "Makefile missing"
	end_section
	printf "\n${R}${BOLD}No Makefile, stopping.${D}\n"
	exit 1
fi

grep -Eq -- '-Wall' Makefile && grep -Eq -- '-Wextra' Makefile && grep -Eq -- '-Werror' Makefile \
	&& record OK "flags -Wall -Wextra -Werror" \
	|| record KO "flags -Wall -Wextra -Werror not all found in Makefile"
grep -Eq '^(fclean)[[:space:]]*:' Makefile && record OK "rule fclean" || record KO "rule fclean missing"
grep -Eq '^(clean)[[:space:]]*:'  Makefile && record OK "rule clean"  || record KO "rule clean missing"
grep -Eq "^(\\\$\\(NAME\\)|$NAME)[[:space:]]*:" Makefile \
	&& record OK "rule \$(NAME)" || record KO "rule \$(NAME) / $NAME missing"
grep -Eq "NAME[[:space:]]*[:?]?=[[:space:]]*$NAME[[:space:]]*$" Makefile \
	&& record OK "NAME = $NAME" || record WARN "NAME = $NAME not found (executable must be named $NAME)"

make fclean > /dev/null 2>&1
BUILD_OUT="$(make 2>&1)"
if [ ! -x "$BIN" ]; then
	record KO "make fclean && make did not produce $NAME" "$(printf '%s\n' "$BUILD_OUT" | tail -20)"
	end_section
	printf "\n${R}${BOLD}Does not compile = 0. Stopping.${D}\n"
	exit 1
fi
record OK "make builds $NAME"
printf '%s\n' "$BUILD_OUT" | grep -qi 'warning' \
	&& record WARN "compiler printed warnings" "$(printf '%s\n' "$BUILD_OUT" | grep -i warning | head -5)"

RELINK="$(make 2>&1)"
printf '%s\n' "$RELINK" | grep -Eq '(^|[[:space:]/])(cc|gcc|clang)[[:space:]]' \
	&& record WARN "make relinks / recompiles when nothing changed" "$RELINK" \
	|| record OK "no relink"

make fclean > /dev/null 2>&1
[ -e "$BIN" ] && record KO "make fclean did not remove $NAME" || record OK "fclean removes $NAME"
make > /dev/null 2>&1
end_section

# ===================================================== FORBIDDEN FUNCS == #

section "Allowed functions ($ALLOWED_FUNCS)"
if [ "$CHECK_FUNCS" -eq 0 ]; then
	echo "  skipped (--no-funcs)"
elif ! command -v nm >/dev/null 2>&1 || ! nm -u "$BIN" > "$TMP/syms" 2>/dev/null; then
	record WARN "could not read symbols with nm, functions NOT checked"
else
	USED=""; BAD_F=""
	for s in $(awk '{print $NF}' "$TMP/syms" | sed 's/@.*//'); do
		[ "$OS" = "Darwin" ] && s="${s#_}"
		case "$s" in _*|dyld_stub_binder) continue ;; esac
		USED="$USED $s"
		case " $ALLOWED_FUNCS open64 " in *" $s "*) ;; *) BAD_F="$BAD_F $s" ;; esac
	done
	if [ -z "$BAD_F" ]; then
		record OK "only allowed functions used:${USED:- none}"
	else
		record KO "forbidden function(s):$BAD_F" \
"(memset/memcpy can be inserted by the compiler, e.g. from \`t_dict d = {0};\`
 with a big array inside, evaluators will still see them)"
	fi
fi
end_section

# ============================================================ MANDATORY == #

section "Mandatory: small numbers"
ok "zero" 0;            ok "one" 1;              ok "five" 5
ok "ten" 10;            ok "eleven" 11;          ok "thirteen" 13
ok "nineteen" 19;       ok "twenty" 20;          ok "twenty one" 21
ok "forty two" 42;      ok "seventy" 70;         ok "ninety nine" 99
end_section

section "Mandatory: hundreds & thousands"
ok "one hundred" 100;            ok "one hundred one" 101
ok "one hundred ten" 110;        ok "one hundred fifteen" 115
ok "two hundred" 200;            ok "nine hundred ninety nine" 999
ok "one thousand" 1000;          ok "one thousand one" 1001
ok "one thousand ten" 1010;      ok "one thousand one hundred" 1100
ok "ten thousand" 10000;         ok "one hundred thousand" 100000
ok "one hundred twenty three thousand four hundred fifty six" 123456
ok "one million" 1000000;        ok "one million one" 1000001
ok "one billion" 1000000000;     ok "one million one thousand" 1001000
end_section

section "Mandatory: beyond unsigned int"
ok "two billion one hundred forty seven million four hundred eighty three thousand six hundred forty seven" 2147483647
ok "two billion one hundred forty seven million four hundred eighty three thousand six hundred forty eight" 2147483648
ok "four billion two hundred ninety four million nine hundred sixty seven thousand two hundred ninety five" 4294967295
ok "four billion two hundred ninety four million nine hundred sixty seven thousand two hundred ninety six" 4294967296
ok "one trillion" 1000000000000
ok "eighteen quintillion four hundred forty six quadrillion seven hundred forty four trillion seventy three billion seven hundred nine million five hundred fifty one thousand six hundred fifteen" 18446744073709551615
ok "eighteen quintillion four hundred forty six quadrillion seven hundred forty four trillion seventy three billion seven hundred nine million five hundred fifty one thousand six hundred sixteen" 18446744073709551616
ok "one undecillion" "1$(zeros 36)"
ok "nine hundred ninety nine undecillion" "999$(zeros 36)"
ok "one undecillion one" "1$(zeros 35)1"
ok "one decillion one million" "1$(zeros 26)1$(zeros 6)"
expect strict "Dict Error" "10^39 (no key big enough) -> Dict Error" -- "$REF" "1$(zeros 39)"
end_section

section "Mandatory: one argument (uses your numbers.dict)"
if [ ! -f numbers.dict ]; then
	record KO "numbers.dict not found next to $NAME (it is the reference resource)"
else
	expect strict "forty two" "42 -> forty two" -- 42
	expect strict "zero" "0 -> zero" -- 0
	expect strict "one hundred thousand" "100000 -> one hundred thousand" -- 100000
	expect strict "Error" "10.4 -> Error" -- 10.4
fi
end_section

section "Mandatory: invalid numbers -> Error"
err "10.4";  err "-42";  err "abc";  err "42abc";  err "";  err "4 2"
err "4-2";   err "0x2A"; err "42e1"
[ "$BONUS_STDIN" -eq 0 ] && expect soft "Error|" "\"-\" without the stdin bonus -> Error" -- "$REF" "-"
expect strict "Error" "invalid number with a bad dict path -> Error" -- "$TMP/nope.dict" "abc"
end_section

section "Edge cases (subject unclear -> only warnings)"
expect soft "forty two|Error"  "\"+42\" -> forty two or Error"   -- "$REF" "+42"
expect soft "forty two|Error"  "\" 42\" -> forty two or Error"   -- "$REF" " 42"
expect soft "forty two|Error"  "\"0042\" -> forty two or Error"  -- "$REF" "0042"
expect soft "zero|Error"       "\"000\" -> zero or Error"        -- "$REF" "000"
expect soft "Error|"           "no argument -> Error or nothing" --
expect soft "Error|"           "3 arguments -> Error or nothing" -- "$REF" 42 42
[ -f numbers.dict ] && expect strict "forty two" "relative dict path: numbers.dict 42" -- numbers.dict 42
end_section

# ================================================================== DICT == #

section "Dictionary parsing"
D1="$TMP/custom.dict";   sed 's/^20: twenty$/20   :     hey everybody !   /' "$REF" > "$D1"
expect strict "hey everybody !" "custom value + trimmed spaces (subject example)" -- "$D1" 20
expect strict "hey everybody ! one" "custom value used inside a bigger number" -- "$D1" 21

D2="$TMP/spaces.dict";   sed 's/: /     :      /; s/$/     /' "$REF" > "$D2"
expect strict "forty two" "lots of spaces around ':' and at line end" -- "$D2" 42

D3="$TMP/nospace.dict";  sed 's/: /:/' "$REF" > "$D3"
expect strict "forty two" "no spaces around ':'" -- "$D3" 42

D4="$TMP/empty_lines.dict"; awk '{print; print ""}' "$REF" > "$D4"; printf '\n\n' >> "$D4"
expect strict "one hundred twenty three thousand four hundred fifty six" "empty lines between entries" -- "$D4" 123456

D5="$TMP/shuffled.dict"; awk '{a[NR]=$0} END{for(i=NR;i>0;i--) print a[i]}' "$REF" > "$D5"
expect strict "one hundred twenty three thousand four hundred fifty six" "entries in reverse order" -- "$D5" 123456

D6="$TMP/mixed.dict";    awk 'NR%2{print} !(NR%2){l[NR]=$0} END{for(i in l) print l[i]}' "$REF" > "$D6"
expect strict "four billion two hundred ninety four million nine hundred sixty seven thousand two hundred ninety five" "entries in mixed order" -- "$D6" 4294967295

D7="$TMP/inner.dict";    sed 's/^1: one$/1:  o n e  /' "$REF" > "$D7"
expect strict "o n e" "spaces inside a value are kept" -- "$D7" 1

D8="$TMP/extra.dict";    cp "$REF" "$D8"; echo "1$(zeros 39): duodecillion" >> "$D8"
expect soft "one duodecillion" "extra bigger key added (10^39) [warn only]" -- "$D8" "1$(zeros 39)"

D9="$TMP/no_newline.dict"; printf '%s' "$(cat "$REF")" > "$D9"
expect soft "one undecillion" "last line without trailing \\n [warn only]" -- "$D9" "1$(zeros 36)"
end_section

section "Dictionary errors -> Dict Error"
expect strict "Dict Error" "dict file does not exist" -- "$TMP/nope.dict" 42
: > "$TMP/empty.dict"
expect strict "Dict Error" "empty dict file" -- "$TMP/empty.dict" 42
grep -v '^40:' "$REF" > "$TMP/no40.dict"
expect strict "Dict Error" "key 40 removed, convert 42" -- "$TMP/no40.dict" 42
grep -v '^100:' "$REF" > "$TMP/no100.dict"
expect strict "Dict Error" "key 100 removed, convert 100" -- "$TMP/no100.dict" 100
grep -v '^1000000:' "$REF" > "$TMP/nomillion.dict"
expect strict "Dict Error" "key million removed, convert 1000000" -- "$TMP/nomillion.dict" 1000000
sed 's/^40: forty$/40 forty/' "$REF" > "$TMP/nocolon.dict"
expect strict "Dict Error" "line without ':'" -- "$TMP/nocolon.dict" 42
{ cat "$REF"; echo "abc: hello"; } > "$TMP/badkey.dict"
expect strict "Dict Error" "key is not a number" -- "$TMP/badkey.dict" 42
{ cat "$REF"; echo "-5: minus five"; } > "$TMP/negkey.dict"
expect strict "Dict Error" "negative key" -- "$TMP/negkey.dict" 42
sed 's/^5: five$/5: /' "$REF" > "$TMP/emptyval.dict"
expect soft "Dict Error" "empty value (\"5: \") [warn only]" -- "$TMP/emptyval.dict" 5
mkdir -p "$TMP/a_dir.dict"
expect soft "Dict Error" "dict path is a directory [warn only]" -- "$TMP/a_dir.dict" 42
end_section

# ================================================================ BONUSES == #

if [ "$BONUS_SYNTAX" -eq 1 ]; then
	section "Bonus: syntax (- , and)"
	has() { # has PATTERN LEVEL LABEL number
		run_prog "$REF" "$4"; crash="$(crash_reason)"
		if [ -n "$crash" ]; then record KO "$3" "-> $crash"
		elif grep -q -- "$1" "$TMP/out"; then record OK "$3"
		else
			[ "$2" = strict ] && st=KO || st=WARN
			record "$st" "$3" "$(show_cmd "$REF" "$4")
got: $(cat -e "$TMP/out")"
		fi
	}
	has "forty-two"   strict "42 uses a hyphen: forty-two" 42
	has "twenty-one"  strict "21 uses a hyphen: twenty-one" 21
	has "ninety-nine" strict "999 -> ...ninety-nine" 999
	has "twenty"      strict "20 has no hyphen" 20
	grep -q -- "-" "$TMP/out" && record KO "20 should not have a hyphen" "got: $(cat -e "$TMP/out")"
	has " and "       soft   "101 uses 'and' (one hundred and one)" 101
	has ","           soft   "1234567 uses ',' between groups" 1234567
	echo "  (all mandatory tests above were compared ignoring - , and)" >> "$SECTION_LOG"
	end_section
fi

if [ "$BONUS_STDIN" -eq 1 ]; then
	section "Bonus: read from stdin with \"-\""
	STDIN_FILE="$TMP/in1"; printf '42\n0\n100000\n' > "$STDIN_FILE"
	expect strict "$(printf 'forty two\nzero\none hundred thousand')" "three numbers, default dict" -- -
	expect strict "$(printf 'forty two\nzero\none hundred thousand')" "three numbers, dict given" -- "$REF" -
	STDIN_FILE="$TMP/in2"; printf '' > "$STDIN_FILE"
	expect soft "" "empty stdin (^D right away) prints nothing" -- "$REF" -
	STDIN_FILE="$TMP/in3"; printf 'abc\n42\n' > "$STDIN_FILE"
	expect soft "$(printf 'Error\nforty two')" "bad line prints Error then continues [warn only]" -- "$REF" -
	STDIN_FILE="$TMP/in4"; printf '4294967296\n1%s\n' "$(zeros 36)" > "$STDIN_FILE"
	expect strict "$(printf 'four billion two hundred ninety four million nine hundred sixty seven thousand two hundred ninety six\none undecillion')" "big numbers on stdin" -- "$REF" -
	STDIN_FILE="$TMP/in5"; printf '7' > "$STDIN_FILE"
	expect soft "seven" "last line without \\n [warn only]" -- "$REF" -
	STDIN_FILE="/dev/null"
	end_section
fi

if [ -n "$BONUS_LANG" ]; then
	section "Bonus: other language ($(basename "$BONUS_LANG"))"
	echo "  ${C}Check these by eye:${D}"
	for n in 0 1 13 42 100 101 1000 123456 1000000 4294967296; do
		run_prog "$BONUS_LANG" "$n"; crash="$(crash_reason)"
		if [ -n "$crash" ]; then record KO "$n -> $crash"
		elif grep -q "Dict Error" "$TMP/out"; then record KO "$n -> Dict Error with your language dict"
		else
			[ "$VERBOSE" -eq 0 ] && [ "$COL" -gt 0 ] && { printf "\n"; COL=0; }
			printf "  %12s -> %s\n" "$n" "$(cat "$TMP/out")"
			PASS=$((PASS + 1))
		fi
	done
	end_section
fi

# ========================================================= MALLOC STRIKE == #
# A tiny library is preloaded into rush-02. It counts every malloc and makes
# call number N return NULL. For each N the program must not crash, must not
# leak what it already allocated, and should print an error (or nothing).

section "Malloc strike (malloc #N returns NULL)"
STRIKE_LIB=""
if [ "$CHECK_STRIKE" -eq 0 ]; then
	echo "  skipped (--no-strike)"
else
	cat > "$TMP/strike.c" << 'EOF'
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>

#ifdef __APPLE__
# define REAL_MALLOC malloc
# define REAL_FREE free
# define MALLOC_NAME strike_malloc
# define FREE_NAME strike_free
#else
void	*__libc_malloc(size_t n);
void	__libc_free(void *p);
# define REAL_MALLOC __libc_malloc
# define REAL_FREE __libc_free
# define MALLOC_NAME malloc
# define FREE_NAME free
#endif

#define TBL 65536
#define TOMB ((void *)1)
static void	*g_tbl[TBL];
static long	g_calls, g_fail_at, g_live;
static int	g_active, g_overflow;

static long	to_long(const char *s)
{
	long	n = 0;

	while (s && *s >= '0' && *s <= '9')
		n = n * 10 + (*s++ - '0');
	return (n);
}

static void	track(void *p, int add)
{
	size_t	i = ((uintptr_t)p >> 4) % TBL;
	size_t	tries = 0;

	while (tries++ < TBL)
	{
		if (add && (g_tbl[i] == NULL || g_tbl[i] == TOMB))
		{
			g_tbl[i] = p;
			g_live++;
			return ;
		}
		if (!add && g_tbl[i] == p)
		{
			g_tbl[i] = TOMB;
			g_live--;
			return ;
		}
		if (!add && g_tbl[i] == NULL)
			return ;
		i = (i + 1) % TBL;
	}
	if (add)
		g_overflow = 1;
}

void	*MALLOC_NAME(size_t n)
{
	void	*p;

	if (!g_active)
		return (REAL_MALLOC(n));
	g_calls++;
	if (g_fail_at && g_calls == g_fail_at)
		return (NULL);
	p = REAL_MALLOC(n);
	if (p)
		track(p, 1);
	return (p);
}

void	FREE_NAME(void *p)
{
	if (p && g_active)
		track(p, 0);
	REAL_FREE(p);
}

static void	put_long(int fd, long n)
{
	char	buf[24];
	int		i = 23;

	if (n < 0)
	{
		write(fd, "-1 ", 3);
		return ;
	}
	buf[i] = ' ';
	do { buf[--i] = '0' + n % 10; n /= 10; } while (n);
	write(fd, buf + i, 24 - i);
}

__attribute__((constructor)) static void	strike_init(void)
{
	g_fail_at = to_long(getenv("STRIKE_AT"));
	g_active = 1;
}

__attribute__((destructor)) static void	strike_fini(void)
{
	char	*path = getenv("STRIKE_REPORT");
	int		fd;

	g_active = 0;
	if (!path || (fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0644)) < 0)
		return ;
	put_long(fd, g_calls);
	put_long(fd, g_overflow ? -1 : g_live);
	write(fd, "\n", 1);
	close(fd);
}

#ifdef __APPLE__
__attribute__((used, section("__DATA,__interpose"))) static struct {
	const void *rep; const void *orig; } g_interpose[] = {
	{(const void *)strike_malloc, (const void *)malloc},
	{(const void *)strike_free, (const void *)free}};
#endif
EOF
	if [ "$OS" = "Darwin" ]; then
		STRIKE_LIB="$TMP/strike.dylib"; PRELOAD_VAR="DYLD_INSERT_LIBRARIES"
		cc -dynamiclib -o "$STRIKE_LIB" "$TMP/strike.c" 2> "$TMP/strike_cc.log" || STRIKE_LIB=""
	else
		STRIKE_LIB="$TMP/strike.so"; PRELOAD_VAR="LD_PRELOAD"
		cc -shared -fPIC -o "$STRIKE_LIB" "$TMP/strike.c" 2> "$TMP/strike_cc.log" || STRIKE_LIB=""
	fi
	[ -z "$STRIKE_LIB" ] && record WARN "could not build the malloc strike library, NOT checked" \
		"$(head -5 "$TMP/strike_cc.log")"
fi

# strike_run FAIL_AT args...  -> sets RC, S_CALLS, S_LIVE ($TMP/out holds stdout)
strike_run() {
	local at="$1"; shift
	rm -f "$TMP/strike.rep"
	{ $TO env "$PRELOAD_VAR=$STRIKE_LIB" STRIKE_AT="$at" STRIKE_REPORT="$TMP/strike.rep" \
		"$BIN" "$@" < "$STDIN_FILE" > "$TMP/out" 2> "$TMP/err"; RC=$?; } 2>/dev/null
	S_CALLS=""; S_LIVE=""
	[ -f "$TMP/strike.rep" ] && read -r S_CALLS S_LIVE < "$TMP/strike.rep"
}

# strike_scenario LABEL EXPECTED_NORMAL_OUTPUT args...
strike_scenario() {
	local label="$1" normal="$2" n total crash got shown=0 bad=0
	shift 2
	strike_run 0 "$@"
	if [ -z "$S_CALLS" ]; then
		record WARN "$label: no strike report (library not loaded, or crash without strike)"
		return
	fi
	total="$S_CALLS"
	if [ "$total" -eq 0 ]; then
		record OK "$label (no malloc used)"
		return
	fi
	[ "$S_LIVE" != "0" ] && [ "$S_LIVE" != "-1" ] && \
		record KO "$label: $S_LIVE block(s) never freed even without a strike" "$(show_cmd "$@")"
	n=1
	while [ "$n" -le "$total" ]; do
		strike_run "$n" "$@"
		crash="$(crash_reason)"
		got="$(cat "$TMP/out")"
		if [ -n "$crash" ]; then
			record KO "$label: malloc #$n/$total fails -> $crash" \
				"$PRELOAD_VAR=$STRIKE_LIB STRIKE_AT=$n $(show_cmd "$@")
-> a malloc result is used without checking for NULL?"
		elif [ -n "$S_LIVE" ] && [ "$S_LIVE" -gt 0 ]; then
			record KO "$label: malloc #$n/$total fails -> $S_LIVE block(s) leaked" \
				"$PRELOAD_VAR=$STRIKE_LIB STRIKE_AT=$n $(show_cmd "$@")
-> on this error path, free what was allocated before returning
output: $(printf '%s\n' "$got" | head -c 120 | cat -e)"
		elif [ -z "$got" ] || [ "$got" = "Error" ] || [ "$got" = "Dict Error" ] || [ "$got" = "$normal" ] \
			|| { [ "$BONUS_SYNTAX" -eq 1 ] && [ "$(printf '%s' "$got" | normalize)" = "$normal" ]; }; then
			record OK "$label: malloc #$n/$total"
		else
			record WARN "$label: malloc #$n/$total fails -> odd output" \
				"$PRELOAD_VAR=$STRIKE_LIB STRIKE_AT=$n $(show_cmd "$@")
output: $(printf '%s\n' "$got" | head -c 160 | cat -e)
-> expected Dict Error / Error / nothing, not half an answer"
		fi
		n=$((n + 1))
	done
	printf "  %s: %d mallocs struck one by one\n" "$label" "$total" >> "$TMP/strike_info"
}

if [ -n "$STRIKE_LIB" ]; then
	: > "$TMP/strike_info"
	strike_scenario "42" "forty two" "$REF" 42
	strike_scenario "4294967296" "four billion two hundred ninety four million nine hundred sixty seven thousand two hundred ninety six" "$REF" 4294967296
	strike_scenario "custom dict" "hey everybody ! one" "$D1" 21
	strike_scenario "Dict Error path" "Dict Error" "$TMP/no40.dict" 42
	[ -f numbers.dict ] && strike_scenario "one argument" "forty two" 42
	if [ "$BONUS_STDIN" -eq 1 ]; then
		STDIN_FILE="$TMP/strike_in"; printf '42\n0\n' > "$STDIN_FILE"
		strike_scenario "bonus stdin" "$(printf 'forty two\nzero')" "$REF" -
		STDIN_FILE="/dev/null"
	fi
	[ "$VERBOSE" -eq 0 ] && [ "$COL" -gt 0 ] && { printf "\n"; COL=0; }
	cat "$TMP/strike_info"
fi
end_section

# ================================================================= LEAKS == #

section "Memory leaks & open file descriptors"
LEAK_CASES=(
	"valid number|$REF|42"
	"big number|$REF|4294967296"
	"invalid number (Error)|$REF|abc"
	"missing dict file (Dict Error)|$TMP/nope.dict|42"
	"missing key (Dict Error)|$TMP/no40.dict|42"
	"bad line (Dict Error)|$TMP/nocolon.dict|42"
	"empty dict (Dict Error)|$TMP/empty.dict|42"
	"custom dict|$D1|21"
)
leak_runner=""
if [ "$CHECK_LEAKS" -eq 0 ]; then
	echo "  skipped (--no-leaks)"
elif command -v valgrind >/dev/null 2>&1; then
	leak_runner="valgrind"
elif [ "$OS" = "Darwin" ] && command -v leaks >/dev/null 2>&1; then
	leak_runner="leaks"
else
	record WARN "neither valgrind nor leaks found, leaks NOT checked"
fi

leak_check() { # label stdin_file args...
	local label="$1" in="$2" log="$TMP/leak.log" rc
	shift 2
	if [ "$leak_runner" = "valgrind" ]; then
		{ valgrind -q --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all \
			--track-fds=yes --error-exitcode=42 "$BIN" "$@" < "$in" > /dev/null 2> "$log"
		rc=$?; } 2>/dev/null
		if [ "$rc" -ge 128 ]; then
			record KO "$label: crashed under valgrind" "$(show_cmd "$@")
$(grep -E 'Invalid|Process terminating|Access not within' "$log" | sed 's/^==[0-9]*== //' | head -3)"
		elif [ "$rc" -eq 42 ]; then
			record KO "$label" "$(show_cmd "$@")
$(grep -E 'definitely|indirectly|possibly|still reachable|Invalid|uninitialised|Mismatched|in use at exit' "$log" | sed 's/^==[0-9]*== //' | sort -u | head -8)"
		elif grep -q 'Open file descriptor [3-9]' "$log"; then
			record WARN "$label: file descriptor left open (missing close?)" \
				"$(show_cmd "$@")"
		else
			record OK "$label"
		fi
	else
		{ MallocStackLogging=1 leaks -quiet -atExit -- "$BIN" "$@" < "$in" > "$log" 2>&1
		rc=$?; } 2>/dev/null
		if [ "$rc" -ne 0 ] && grep -q 'leaks for' "$log" && ! grep -q ' 0 leaks for' "$log"; then
			record KO "$label" "$(show_cmd "$@")
$(grep -E 'leaks for|Leak:' "$log" | head -6)"
		else
			record OK "$label"
		fi
	fi
}

if [ -n "$leak_runner" ]; then
	echo "  using $leak_runner (this part is slow)..."
	for c in "${LEAK_CASES[@]}"; do
		IFS='|' read -r label dict num <<< "$c"
		leak_check "$label" /dev/null "$dict" "$num"
	done
	[ -f numbers.dict ] && leak_check "one argument (numbers.dict)" /dev/null 42
	if [ "$BONUS_STDIN" -eq 1 ]; then
		printf '42\nabc\n4294967296\n' > "$TMP/leak_in"
		leak_check "bonus stdin" "$TMP/leak_in" "$REF" -
	fi
	[ -n "$BONUS_LANG" ] && leak_check "bonus language dict" /dev/null "$BONUS_LANG" 123456
fi
end_section

# ================================================================ SUMMARY == #

[ "$KEEP_BUILD" -eq 0 ] && make fclean > /dev/null 2>&1

TOTAL=$((PASS + FAIL + WARN))
printf "\n${BOLD}==================== RESULT ====================${D}\n"
printf "  ${G}OK: %d${D}   ${R}KO: %d${D}   ${Y}WARN: %d${D}   (total %d)\n" "$PASS" "$FAIL" "$WARN" "$TOTAL"
if [ "$FAIL" -eq 0 ]; then
	printf "  ${G}${BOLD}All required checks passed.${D}"
	[ "$WARN" -gt 0 ] && printf " ${Y}Read the warnings, an evaluator may test those.${D}"
	printf "\n"
else
	printf "  ${R}${BOLD}Some checks failed.${D}\n"
fi
printf "  Full trace: %s\n" "$TRACE"
[ "$KEEP_BUILD" -eq 0 ] && printf "  (ran make fclean so nothing extra gets pushed, use --keep to skip)\n"
printf "  ${BOLD}Note:${D} a tester passing is not a guaranteed 100%%, the defense is about\n"
printf "  explaining your code, so make sure every teammate can walk through it.\n"
[ "$FAIL" -eq 0 ]
