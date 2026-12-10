# Top-down spa layout pictures

`scene.py` draws a plot from above (street at the bottom) from the Rojo model files in `assets/clean-a-cat/rbx`: the plot, the wall counter on the walk-in plot, the wash tub, the three helpers' wash stands with their helpers, the builder, the door paths the layout specs keep clear and, if given, the helpers' walk. Made for issue 2839 (`library/areas/gameplay/helper-row-2839.png`).

    pip install matplotlib
    python3 -I scene.py '{"inside":{"stands":{"Jo":[-11,17],"Lou":[-3,17],"Sam":[13.2,17]},"title":"Walk-in spa","out":"/tmp/inside.png"}}'

Keys are `small`, `big`, `inside`; positions are plot frame (x, z) from `SpaLayout`. Parts higher than 6 studs off the floor are left out (roof, ceiling).
