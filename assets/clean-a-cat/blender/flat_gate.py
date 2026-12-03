"""The flat model gate (issue 1579): fails any flat figure that is not flat.

A flat figure (`rbx_export.flatten`, the customers `CleanACat_NPC_Townsfolk_<Name>`) is one Model of loose anchored
parts. Code keeps every part's rest frame once and lays them all out in one move, so the model must hold nothing that
moves parts by itself and nothing a draw could miss. This file has no Blender in it, so it runs anywhere:

    python3 assets/clean-a-cat/blender/flat_gate.py            checks every rbx/*.model.json whose root says Flat
    python3 assets/clean-a-cat/blender/flat_gate.py FILE ...   checks those files (each must be flat)

It ends with exit code 1 and one line per problem when a model fails. `rbx_export.write_model` runs the same check on
every flat model it writes, so a build can not write a bad one.

A flat model passes when:
  - the root is a Model with `Flat` = true and a PrimaryPart that is one of its parts;
  - every child of the root is a Part or WedgePart, and a part holds nothing but Attachments (no child Model, no
    Folder, no weld, motor or constraint anywhere);
  - every part is anchored;
  - every part has a `Piece` attribute from PIECES and a name that ends in it;
  - the root has a Vector3 `Joint<Piece>` for every piece but Body, and every piece in PIECES has at least one part;
  - the root's `PartCount` is the number of parts (the client waits for that many before it copies the model);
  - the lowest part rests on the pivot's floor (within FLOOR);
  - `Grip` is in a right arm part and `Overhead` in a body part.
"""
import glob
import json
import os
import sys

PIECES = ("Body", "Head", "ArmL", "ArmR", "LegL", "LegR")
PART_CLASSES = ("Part", "WedgePart")
FLOOR = 0.05
HERE = os.path.dirname(os.path.abspath(__file__))
RBX = os.path.join(HERE, "..", "rbx")


def _bottom(part):
    """The lowest point of a part's box in the model's space."""
    cf = part["properties"]["CFrame"]["CFrame"]
    size = part["properties"]["Size"]
    row = cf["orientation"][1]
    return cf["position"][1] - sum(abs(row[i]) * size[i] / 2 for i in range(3))


def problems(tree, name):
    """Every way `tree` (a .model.json dict) fails the gate, as text lines; empty when it passes."""
    out = []
    attrs = tree.get("attributes", {})
    if tree.get("className") != "Model":
        return [f"{name}: the root is a {tree.get('className')}, not a Model"]
    if attrs.get("Flat") is not True:
        out.append(f"{name}: the root has no Flat = true")
    parts = []
    for child in tree.get("children", []):
        cls = child.get("className")
        if cls not in PART_CLASSES:
            out.append(f"{name}: the root holds a {cls} named {child.get('name')}; only parts may sit in a flat model")
            continue
        parts.append(child)
        for inner in child.get("children", []):
            if inner.get("className") != "Attachment":
                out.append(f"{name}: part {child.get('name')} holds a {inner.get('className')} named "
                           f"{inner.get('name')}; a part may hold Attachments only")
            elif inner.get("children"):
                out.append(f"{name}: Attachment {inner.get('name')} holds children")
    seen = {p: 0 for p in PIECES}
    for part in parts:
        label = part.get("name", "?")
        if part.get("properties", {}).get("Anchored") is not True:
            out.append(f"{name}: part {label} is not anchored")
        piece = part.get("attributes", {}).get("Piece")
        if piece not in PIECES:
            out.append(f"{name}: part {label} has Piece = {piece!r}; it must be one of {', '.join(PIECES)}")
            continue
        seen[piece] += 1
        if not label.endswith("_" + piece):
            out.append(f"{name}: part {label} says Piece = {piece} but its name does not end in _{piece}")
    for piece in PIECES:
        if seen[piece] == 0:
            out.append(f"{name}: no part has Piece = {piece}")
        if piece == "Body":
            continue
        joint = attrs.get("Joint" + piece)
        ok = (isinstance(joint, dict) and isinstance(joint.get("Vector3"), list) and len(joint["Vector3"]) == 3
              and all(isinstance(v, (int, float)) for v in joint["Vector3"]))
        if not ok:
            out.append(f"{name}: the root has no Vector3 Joint{piece}")
    count = attrs.get("PartCount")
    count = count.get("Float64") if isinstance(count, dict) else count
    if count != len(parts):
        out.append(f"{name}: PartCount is {count!r} but the model has {len(parts)} parts")
    target = attrs.get("Rojo_Target_PrimaryPart")
    if not target or sum(1 for p in parts if p.get("attributes", {}).get("Rojo_Id") == target) != 1:
        out.append(f"{name}: the PrimaryPart ({target!r}) is not one of the model's parts")
    if parts:
        low = min(_bottom(p) for p in parts)
        pivot = tree.get("properties", {}).get("WorldPivotData", {}).get("OptionalCFrame", {}).get("position")
        if pivot is None:
            out.append(f"{name}: the root has no stored pivot")
        elif abs(low - pivot[1]) > FLOOR:
            out.append(f"{name}: the lowest part is {low - pivot[1]:+.3f} from the pivot's floor (limit {FLOOR})")
    for wanted, piece in (("Grip", "ArmR"), ("Overhead", "Body")):
        homes = [p.get("attributes", {}).get("Piece") for p in parts
                 for a in p.get("children", []) if a.get("name") == wanted]
        if homes != [piece]:
            out.append(f"{name}: wanted one {wanted} Attachment in a {piece} part, found it in {homes}")
    return out


def check_file(path, must_be_flat):
    with open(path) as f:
        tree = json.load(f)
    name = os.path.basename(path)[:-len(".model.json")]
    if not must_be_flat and tree.get("attributes", {}).get("Flat") is not True:
        return None
    return problems(tree, name)


def main(argv):
    files = argv or sorted(glob.glob(os.path.join(RBX, "*.model.json")))
    checked, bad = 0, []
    for path in files:
        found = check_file(path, must_be_flat=bool(argv))
        if found is None:
            continue
        checked += 1
        bad.extend(found)
    for line in bad:
        print("FLAT GATE:", line)
    print(f"flat gate: {checked} flat models checked, {len(bad)} problems")
    if checked == 0:
        print("FLAT GATE: no flat model was found")
        return 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
