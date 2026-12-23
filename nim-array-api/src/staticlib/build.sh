#!/bin/sh
# Arraymancer as a static library: build its float64 kernels once, link them from Nim 2 and from
# Nimony, and time the client builds against importing Arraymancer as source.
# Needs Nim 2.4 (NIM), Arraymancer installed with nimble, NIMONY = bin/nimony, libblas/liblapack.
# Writes results.txt and the outputs out_*.txt, which the page reads.
set -e
cd "$(dirname "$0")"
: "${NIMONY:?set NIMONY to the nimony binary}"
NIM=${NIM:-nim}
B="-d:release --hints:off --warnings:off"
now() { date +%s.%N; }
since() { echo "$(now) - $1" | bc; }
rm -rf nc_* objs *.a *.o full withlib
# 1. the library, once
t=$(now); "$NIM" c $B --app:staticlib --noMain --nimMainPrefix:am --nimcache:nc_lib -o:libamkernels.a amkernels.nim
lib=$(since $t)
# 2. one object, every symbol local but the exported ones (else two Nim runtimes collide at link)
mkdir objs && (cd objs && ar x ../libamkernels.a && ld -r -o ../amk_all.o ./*.o)
printf 'am_matmul\nam_exp\nam_sum\nam_svd_values\namNimMain\n' > keep.txt
objcopy --keep-global-symbols=keep.txt amk_all.o amk.o && ar rcs libamk.a amk.o
# 3. the clients, cold then warm
t=$(now); "$NIM" c $B --nimcache:nc_full -o:full client_full.nim; fullCold=$(since $t)
t=$(now); "$NIM" c $B --nimcache:nc_full -o:full client_full.nim; fullWarm=$(since $t)
t=$(now); "$NIM" c $B --nimcache:nc_cl --passL:libamk.a --passL:-lm -o:withlib client_lib.nim; libCold=$(since $t)
t=$(now); "$NIM" c $B --nimcache:nc_cl --passL:libamk.a --passL:-lm -o:withlib client_lib.nim; libWarm=$(since $t)
./full > out_full.txt; ./withlib > out_lib.txt
"$NIMONY" c -r client_nimony.nim 2>&1 | grep -v -E '^\[[0-9]+\]' > out_nimony.txt
{
  echo "library build (once)     $lib s, $(du -k libamk.a | cut -f1) KB"
  echo "import Arraymancer: cold $fullCold s, warm $fullWarm s, $(cat nc_full/*.c | wc -l) lines of C"
  echo "link the library:   cold $libCold s, warm $libWarm s, $(cat nc_cl/*.c | wc -l) lines of C"
  echo "machine: $(nproc) cores, $("$NIM" -v | head -1)"
} > results.txt
rm -rf nc_* objs amk_all.o amk.o libamkernels.a keep.txt full withlib nimcache client_nimony
