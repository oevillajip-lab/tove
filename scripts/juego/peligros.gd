class_name Peligros
extends RefCounted
## Regla de todo el juego: con un peligro encima no se guarda el punto de control ni empieza otro peligro. El que persigue
## o arrasa se anota en el grupo "peligros" y contesta acecha(); al reaparecer, cada uno arranca de cero.


static func hay(quien: Node) -> bool:
	return quien.get_tree().get_nodes_in_group("peligros").any(func(p): return p != quien and p.acecha())
