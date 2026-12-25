grep -av "^tick\|SHOT\|< CatStage\|Fx_WashPops" /tmp/out/$1.log | sed -n "$2,\$p" | cut -c1-420
