"""Scrive scene Godot (.tscn) da Python: solo le funzioni comuni.

Serve a comporre la prima versione di una stanza. Dopo, la stanza si ritocca
nell'editor: rilanciare lo script cancella i ritocchi fatti a mano.
"""
FOREST = "res://KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/"
DUNGEON = "res://KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/"


class Scene:
    def __init__(self):
        self._external = {}
        self._internal = []
        self._body = []

    def ext(self, path, kind="PackedScene"):
        """Riferimento a una risorsa del progetto."""
        if path not in self._external:
            self._external[path] = (kind, "r%d" % len(self._external))
        return 'ExtResource("%s")' % self._external[path][1]

    def tree(self, name):
        return self.ext(FOREST + name + "_Color1.gltf")

    def dungeon(self, name):
        return self.ext(DUNGEON + name + ".gltf")

    def box_shape(self, name, x, y, z):
        """Aggiunge un BoxShape3D e ne restituisce il riferimento."""
        self._internal += [f'[sub_resource type="BoxShape3D" id="{name}"]', f"size = Vector3({x:g}, {y:g}, {z:g})", ""]
        return f'SubResource("{name}")'

    def node(self, name, parent, instance=None, kind=None, node_paths=None, **properties):
        """Aggiunge un nodo. `node_paths`: proprietà che puntano ad altri nodi."""
        line = f'[node name="{name}"'
        line += f' type="{kind}"' if kind else ""
        line += f' parent="{parent}"' if parent else ""
        if node_paths:
            line += " node_paths=PackedStringArray(%s)" % ", ".join(f'"{p}"' for p in node_paths)
        line += f" instance={instance}" if instance else ""
        self._body += [line + "]"] + [f"{k} = {v}" for k, v in properties.items()] + [""]

    def layer(self, name, parent, models, area, count, clearings, scale, material, seed, y, front=False):
        """Una fascia di vegetazione (ForestLayer). `area` è (x, z, larghezza, profondità).

        Con `front` è in primo piano: niente ombra, e scende con la telecamera.
        """
        more = {"below_view": "true"} if front else {}
        self.node(name, parent, kind="Node3D", position=vec(0, y, 0),
            script=self.ext("res://world/scenery/forest_layer.gd", "Script"),
            models="Array[PackedScene]([%s])" % ", ".join(self.tree(m) for m in models),
            area="Rect2(%g, %g, %g, %g)" % area, count=count,
            clearings="Array[Vector2]([%s])" % ", ".join("Vector2(%g, %g)" % c for c in clearings),
            scale_range="Vector2(%g, %g)" % scale,
            material=self.ext("res://world/scenery/materials/%s.tres" % material, "Material"),
            random_seed=seed, cast_shadow=str(not front).lower(), **more)

    def save(self, path):
        lines = ["[gd_scene format=3]", ""]
        lines += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for p, (t, i) in self._external.items()]
        with open(path, "w") as out:
            out.write("\n".join(lines + [""] + self._internal + self._body))


def vec(*values):
    return "Vector3(%s)" % ", ".join(f"{v:g}" for v in values)
