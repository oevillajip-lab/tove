#!/usr/bin/env bash
# Se ejecuta desde la raíz de tove. El segundo checkout contiene la portada y ambas demos.
set -euo pipefail
case "$GITHUB_REF" in
  refs/heads/main) destino=v2; pagina=index.html ;;   # una sola rama (19/12/2026): publica la V2 y la página por mundos
  *) echo "Rama sin demo asignada" >&2; exit 1 ;;
esac

sitio=.sitio
test -s "$sitio/index.html"
test -f "$sitio/.nojekyll"
test -d "$sitio/.git"
for archivo in index.html index.js index.wasm index.pck; do
  test -s "build/web/$archivo"
done

# El juego se pide con el número de prueba: el navegador nunca abre el de una versión anterior.
v=${GITHUB_RUN_NUMBER:-0}
sed -i "s/\"executable\":\"index\"/&,\"mainPack\":\"index.pck?v=$v\"/" build/web/index.html
grep -q "index.pck?v=$v" build/web/index.html

# El HTML de Godot usa rutas relativas index.*. La portada ocupa el index.html raíz.
mkdir -p "$sitio/$destino"
for archivo in build/web/index.*; do
  nombre=${archivo##*/}
  case "$nombre" in
    index.html) nombre=$pagina ;;
    *.import) continue ;;
  esac
  cp "$archivo" "$sitio/$destino/$nombre"
done

# Rama experimental: la página para probar por mundos y su tarjeta en la portada (una sola vez).
if [[ "$destino" == v2 ]]; then
  sed "s#href=\"v2/?mundo=\([0-9]\)\"#href=\"v2/?mundo=\1\&v=$v\"#; s#href=\"v2/\"#href=\"v2/?v=$v\"#; s#Versión experimental (V2)#Prueba $v#" web/mundos.html > "$sitio/mundos.html"
  if ! grep -q 'href="mundos.html"' "$sitio/index.html"; then
    tarjeta='<a href="mundos.html" style="--foto:url(monte.png)"><strong><small>V2 · Por mundos</small>Elegir un mundo</strong><i aria-hidden="true"><svg width="18" height="20" viewBox="0 0 18 20"><path fill="currentColor" d="M2 1L17 10 2 19Z"/></svg></i></a>'
    sed -i "s#</nav>#${tarjeta}\n</nav>#" "$sitio/index.html"
    sed -i 's#</style>#nav{grid-template-columns:repeat(auto-fit,minmax(230px,1fr))}\n</style>#' "$sitio/index.html"
  fi
fi

git -C "$sitio" config user.name "Tové CI"
git -C "$sitio" config user.email "ci@tove"
git -C "$sitio" add -- "$destino" mundos.html index.html
if git -C "$sitio" diff --cached --quiet; then
  echo "La demo ya está actualizada."
  exit 0
fi
git -C "$sitio" commit -m "Demo ${GITHUB_REF#refs/heads/} · ${GITHUB_SHA:0:8}"

# Si la otra rama se adelantó, incorporar su actualización sin forzar el push.
for intento in 1 2 3; do
  actual=$(git ls-remote --exit-code origin "$GITHUB_REF" | cut -f1)
  if [[ "$actual" != "$GITHUB_SHA" ]]; then
    echo "Hay un commit más reciente en la rama. Se omite esta publicación."
    exit 0
  fi
  if git -C "$sitio" push origin HEAD:main; then exit 0; fi
  git -C "$sitio" fetch origin main
  git -C "$sitio" rebase FETCH_HEAD
done
exit 1
