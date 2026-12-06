# Desarrollo de ani-cli

`ani-cli` es un script POSIX que busca episodios en JKAnime y AnimeAV1, resuelve los enlaces y los entrega al reproductor seleccionado.

## Requisitos para contribuir

- Conocimientos básicos de shell y solicitudes HTTP.
- `curl`, `sed`, `grep`, `awk` y un editor capaz de inspeccionar respuestas HTML/JSON.
- Un reproductor compatible para comprobar la reproducción.

## Flujo de proveedores

El recorrido de cada fuente es:

1. Buscar títulos y devolver identificadores junto con sus nombres visibles.
2. Obtener la lista de episodios del título seleccionado.
3. Consultar los datos del reproductor para el episodio elegido.
4. Extraer enlaces reproducibles y entregar el seleccionado al reproductor.

Los identificadores y nombres visibles se manejan en listas separadas por tabuladores. `id` contiene el identificador de la fuente y `ep_no` el episodio seleccionado. Busca el patrón más cercano en `ani-cli-core` antes de modificar un proveedor.

## Comprobaciones

```sh
./tests/sanity.sh
```

La suite local no necesita red. Las verificaciones que consultan proveedores están separadas y deben ejecutarse solo cuando sean pertinentes.

## Licencia

El proyecto deriva de [ani-cli](https://github.com/pystardust/ani-cli) y conserva su atribución y licencia GPL-3.0-or-later. Mantén ambos avisos al modificar el código.
