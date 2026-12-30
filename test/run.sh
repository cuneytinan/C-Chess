#!/bin/bash
# Checks l1.c, l2.c and lowest.c. Needs gcc, clang, rustc and node.
# Usage: bash test/run.sh [games]     random games per mode and build (default 5: about 12 minutes on two cores)
#   BUILDS="gcc -O2" bash test/run.sh     only that build (default: gcc -O0, gcc -O2, clang -O0, clang -O2)
#   PART="games" bash test/run.sh         only one part: typed, games, moves, memory
set -u
cd "$(dirname "$0")"; N=${1:-5}; B=$(mktemp -d); trap 'rm -rf "$B"' EXIT; export B
IFS=, read -ra BUILDS <<< "${BUILDS:-gcc -O0,gcc -O2,clang -O0,clang -O2}"
part() { [ -z "${PART:-}" ] || [ "$PART" = "$1" ]; }
fail() { echo "  FAIL $*"; echo x >> "$B/failed"; }
rustc -O -o "$B/oracle" oracle.rs 2>/dev/null || { echo "oracle.rs does not build"; exit 1; }
wc -c ../l1.c ../l2.c ../lowest.c | head -3

# the board of every reference screen but the first, White at the bottom: what lowest.c prints
boards() { awk '/^   [^ ]( [^ ]){7} [1-8]$/ { s = $1 $2 $3 $4 $5 $6 $7 $8; r[n++] = s; if (n == 1) w = $9 == 8
  if (n == 8) { if (g++) for (i = 0; i < 8; i++) { s = r[w ? i : 7 - i]; if (!w) { t = ""; for (j = 8; j; j--) t = t substr(s, j, 1); s = t } print s } n = 0 } }'; }
ref() { [ "$1" = 1 ] && node ref/L1_nonbrowser.cjs || node ref/L2_noblocked.cjs; }

# $B/in/<version>/<name>.in and .out: moves typed, and the exact output expected
mkdir -p "$B"/in/{l1,l2,lowest}
want() { # want <name> <typed> <what the reference is given: bad lines replaced by zz>
  local v; for v in 1 2; do cp "$2" "$B/in/l$v/$1.in"; ref $v < "$3" > "$B/in/l$v/$1.out"; done; }
want_lowest() { cp "$2" "$B/in/lowest/$1.in"; ref 1 < "$3" > "$B/s"; local n; n=$(grep -c '\[2J' "$B/s")
  head -n $((n - 1)) "$2" > "$B/in/lowest/$1.in"; boards < "$B/s" > "$B/in/lowest/$1.out"; }

if part typed || part memory; then
  while read -r name moves; do case $name in ''|'#'*) continue;; esac
    printf '%b' "${moves// /\\n}\n" > "$B/m"; want "$name" "$B/m" "$B/m"
    grep . "$B/m" | tr A-Z a-z > "$B/n"; want_lowest "$name" "$B/n" "$B/n"
  done < sequences.txt
  # nothing but a1 to h8 is a square: before every good move, all of these are typed and must be ignored
  long() { printf "%0$1d" 0 | tr 0 x; }
  { printf '%s\n' i1i3 q1q3 h9 'h2!5' e e2 e2e 0e2e4 +e2e4 -e2e4 'e2 e4' e2-e4 i1a3 a0a3 e2e9 e2e0 e2i4 '`2`4' 2e4e '%s%s%n%n' 99999 zzzzz vvvvv -zzzz 4e2e
    printf '\xff\xfe\xfd\n\xe1\xb2\xe1\xb4\n\xc5\xb2e4\ne2\xe54\n\x01e2e4\ne2\x01e4\n\x05\x12\x05\x14\nE\x12E\x14\n\x00e2e4\ne2\x00e4\n'
    for n in 1 5 98 99 127 255 1023 4095 100000; do echo "$(long $n)e2e4"; done; } > "$B/bad"
  { printf '\n\n e2e4\n\te2e4\n\r\n'; cat "$B/bad"; } > "$B/bad12"
  : > "$B/m"; : > "$B/r"; : > "$B/n"; : > "$B/q"
  while read -r good plain; do
    cat "$B/bad12" >> "$B/m"; sed 's/.*/zz/' "$B/bad12" >> "$B/r"; printf '%b\n' "$good" >> "$B/m"; echo "$plain" >> "$B/r"
    cat "$B/bad" >> "$B/n"; sed 's/.*/zz/' "$B/bad" >> "$B/q"; printf '%b\n' "$plain" >> "$B/n"; echo "$plain" >> "$B/q"
  done <<< "e2e4 e2e4
E7E5 e7e5
g1F3xyz g1f3
b8c6$(long 5000) b8c6
f1c4\\r f1c4
g8f6!! g8f6
e1g1\\0zz e1g1"
  want bad-lines "$B/m" "$B/r"; want_lowest bad-lines "$B/n" "$B/q"
  printf 'e2e4\ne7e5' > "$B/m"; want no-final-newline "$B/m" "$B/m"; : > "$B/m"; want empty-file "$B/m" "$B/m"
  # every byte as promotion letter: r, b, n count, all others are a queen
  for c in $(seq 0 255); do [ "$c" = 10 ] && continue; x=$(printf '\\x%02x' "$c")
    case $c in 82|66|78|114|98|110) l=$x;; *) l=;; esac
    printf "a2a4\nb7b5\na4b5\na7a6\nb5a6\nc8b7\na6b7\nh7h6\nb7a8$x\n" > "$B/m"; printf "a2a4\nb7b5\na4b5\na7a6\nb5a6\nc8b7\na6b7\nh7h6\nb7a8$l\n" > "$B/r"
    if [ "$l" ] || [ $((c % 16)) = 0 ] || [ "$c" -lt 34 ]; then want "promotion-byte-$c" "$B/m" "$B/r"; fi
  done
fi
if part games; then for s in $(seq 1 "$N"); do
  "$B/oracle" random "$s" 2 > "$B/in/l1/random-$s.in"; ref 1 < "$B/in/l1/random-$s.in" > "$B/in/l1/random-$s.out"
  want_lowest "random-$s" "$B/in/l1/random-$s.in" "$B/in/l1/random-$s.in"
  for m in 0 1; do "$B/oracle" random "$s" $m > "$B/in/l2/random-$s-$m.in"; ref 2 < "$B/in/l2/random-$s-$m.in" > "$B/in/l2/random-$s-$m.out"; done
done; fi

export LIMIT=$(command -v timeout > /dev/null && echo "timeout 600")
one() { $LIMIT "$1" < "$2.in" 2>/dev/null | cmp -s - "$2.out" || { echo "  FAIL ${1##*/} ${2##*/}"; echo x >> "$B/failed"; }; }; export -f one
part typed || part games && for v in l1 l2 lowest; do
  n=$(ls "$B/in/$v" | grep -c '\.in$'); [ "$n" = 0 ] && continue
  for c in "${BUILDS[@]}"; do x="$B/$v ${c// /}"; $c -std=gnu89 -w -o "$x" ../$v.c || { fail "$v.c does not build: $c"; continue; }
    ls "$B/in/$v"/*.in | sed 's/\.in$//' | xargs -d '\n' -P "$(nproc)" -I{} bash -c 'one "$@"' _ "$x" {}
    echo "$v.c, $c: $n inputs compared with the reference, byte for byte"
  done
done
part games && for v in l1 l2; do echo "$v endings: $(for f in "$B"/in/$v/random*.out; do grep -ao '^   \(B#\|W#\|SM\|IM\|3R\|50\)' "$f" | tail -1; done | sort | uniq -c | tr -s ' \n' ' ')"; done

if part moves; then
  for f in edge stress; do "$B/oracle" probe < $f.txt > "$B/$f.want"; done
  for v in l1 l2 lowest; do
    sed 's/+i+f\*65536^/+rec(i+f*65536)^/; s/for(j=5e4;j--;)for(/for(j=5e4;j--;)if(b[j\/25])for(/' ../$v.c > "$B/$v.c"
    [ "$(grep -c 'rec(.*\|if(b\[j/25\])' "$B/$v.c")" = 1 ] || fail "$v.c: probe hook not placed"
    gcc -O2 -std=gnu89 -w $([ $v = lowest ] && echo -DLOWEST) -DENGINE="\"$B/$v.c\"" -o "$B/probe-$v" probe.c || fail "probe-$v"
    for f in edge stress; do "$B/probe-$v" < $f.txt | cmp -s - "$B/$f.want" && echo "$v.c: $(grep -vc '^#\|^$' $f.txt) $f positions same as oracle" || fail "$v.c $f.txt"; done
    while read -r want d fen; do got=$("$B/probe-$v" perft "$fen" "$d" < /dev/null); [ "$got" = "$want" ] && echo "$v.c: perft $d = $got" || fail "$v.c perft $want got $got"; done <<'P'
8902 3 rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq -
97862 3 r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -
43238 4 8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -
9467 3 r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq -
62379 3 rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ -
89890 3 r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - -
P
  done
fi

if part memory; then for v in l1 l2 lowest; do for c in gcc clang; do
  $c -std=gnu89 -w -g -O1 -fsanitize=address,undefined -o "$B/san" ../$v.c 2>/dev/null || { echo "$v.c, $c: no sanitizer here, skipped"; continue; }
  ls "$B/in/$v"/*.in | grep -v 'random\|promotion-byte' | xargs -d '\n' -P "$(nproc)" -I{} sh -c '"$1" < "$2" 2>&1 >/dev/null; true' _ "$B/san" {} > "$B/log"
  n=$(ls "$B/in/$v"/*.in | grep -vc 'random\|promotion-byte')
  [ -s "$B/log" ] && fail "$v.c, $c sanitizer: $(grep -m1 -a 'ERROR\|runtime error' "$B/log")" || echo "$v.c, $c: address and undefined-behaviour sanitizers silent on $n inputs"
done; done; fi
[ -e "$B/failed" ] && { echo "SOME CHECKS FAILED"; exit 1; } || echo "all passed"
