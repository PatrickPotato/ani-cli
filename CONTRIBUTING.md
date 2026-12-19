# Cómo contribuir

## Cambios

- Mantén ejecutables los scripts correspondientes.
- Actualiza `README.md` y `ani-cli.1` si cambian el comportamiento, las opciones, las dependencias o la instalación.
- Mantén `ani-cli.cmd`, `ani-cli.ps1`, `install.sh`, `install.ps1` y los manifiestos de distribución sincronizados con el launcher y sus rutas.
- No añadas dependencias sin una necesidad clara; revisa todos sus usos antes de retirar una.
- Conserva las fuentes de anime en español y la atribución/licencia del proyecto original.
- Mantén los cambios enfocados.

Antes de enviar cambios al shell, ejecuta `tests/sanity.sh`. Las comprobaciones que acceden a proveedores externos deben ejecutarse solo cuando sea apropiado para el cambio.

## Incidencias

Incluye el comando usado (`ani-cli`), la versión (`ani-cli -V`), el sistema operativo, el shell y el título afectado. Indica la fuente si resulta relevante y agrega la salida de terminal que ayude a reproducir el problema.
