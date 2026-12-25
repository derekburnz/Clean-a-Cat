cd /home/user/$1/games/clean-a-cat/tools/cloudcheck; shift; s=$1; shift
REAL=1 NORAY=1 $ENVX timeout 170 node mp.mjs /home/user/mp/$s.luau "$1" ${2:-900} 2>&1 | grep -v "BADSAVE\|^KV"
