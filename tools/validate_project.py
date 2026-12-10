"""Verifica referências res:// e JSON. Não substitui o compilador da Godot."""
import json, pathlib, re, sys

root = pathlib.Path(__file__).resolve().parent.parent
errors = []
for f in root.rglob("*"):
    if f.suffix in {".gd", ".tscn", ".godot"}:
        for ref in re.findall(r'res://([^"\'\s]+)', f.read_text(encoding="utf-8")):
            if not (root / ref).exists():
                errors.append(f"{f.name}: não existe res://{ref}")
    elif f.suffix == ".json":
        try:
            json.loads(f.read_text(encoding="utf-8"))
        except ValueError as e:
            errors.append(f"{f.name}: {e}")
print("\n".join(errors) or "Estrutura OK")
sys.exit(1 if errors else 0)
