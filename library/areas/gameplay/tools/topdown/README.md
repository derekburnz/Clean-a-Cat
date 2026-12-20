# Top-down spa layout pictures

`scene.py` draws a plot from above (street at the bottom) from the Rojo model files in `assets/clean-a-cat/rbx`: the plot, the wall counter on the walk-in plot, the wash tub, the three helpers' wash stands with their helpers, the builder, the door paths the layout specs keep clear and, if given, the helpers' walk. Made for issue 2839 (`library/areas/gameplay/past-work/helper-row-2839.png`).

    pip install matplotlib
    python3 -I scene.py '{"inside":{"stands":{"Jo":[-11,17],"Lou":[-3,17],"Sam":[13.2,17]},"title":"Walk-in spa","out":"/tmp/inside.png"}}'

Keys are `small`, `big`, `inside`; positions are plot frame (x, z) from `SpaLayout`. Parts higher than 6 studs off the floor are left out (roof, ceiling).

## The town square

`town.py` draws Bubble Square from above with every station prop on its spot, the spa walks and the walk-up rings, for a before and after picture when a station moves (issue 3307, `TownPropRules.SPREAD` and `ASIDE`):

    python3 -I town.py '[{"title":"After","out":"/tmp/after.png","view":[-80,15,-95,0],"spread":{"Advent":["EventBooth",-14.5,57],"Feedback":["Stall",-15,54]}}]'

Check a new spot against what the picture leaves out too: the winter lights hang over the paving's edge (radius 59.5 up, 6.4 studs high) and a hedge row stands at radius 67 on every lawn.
