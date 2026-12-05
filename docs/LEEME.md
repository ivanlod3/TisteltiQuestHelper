1.0.2: mitigación temporal de taint. Motor ampliado pausado; se conserva el seguimiento original y las preferencias. Ejecuta /reload tras instalar.

# TisteltiQuestHelper

Herramientas de misiones para **WoW Forever 1.60.1**, interfaz **16001**. La interfaz del addon está en español.

## Instalación

Descarga el ZIP instalable de [Releases](https://github.com/ivanlod3/TisteltiQuestHelper/releases/latest) y extrae `TisteltiUtils_QuestHelper` dentro de `Interface/AddOns`. Conserva ese nombre de carpeta. No uses el ZIP automático del código fuente. Activa el addon y recarga la interfaz. Las opciones guardadas se conservan.

## Qué incluye

Zonas plegables, ordenación y desplazamiento del rastreador nativo; buscador; filtro reversible de entregables; iconos y progreso en placas; macro personal QuestHelper; avisos configurables de grupo; compartir progreso manualmente; marcadores opcionales de objetos en bolsas y Baganator; ajustes de apariencia.

Abre `/qh options` o el desplegable nativo de addons debajo del calendario para configurar. El motor nativo ampliado está activado por defecto para Forever 1.60.1 builds 71139 y 71309. Conserva la casilla para desactivarlo y ejecuta `/reload` si necesitas restaurar los métodos originales. Las versiones no revisadas mantienen el rastreador original. En combate se prioriza el progreso nativo; las ampliaciones pueden aplazarse si hay restricciones. La X limpia y cierra el buscador. La opción «Mantener búsqueda al perder el foco» conserva una búsqueda con texto al pulsar fuera; desactivada, la limpia y cierra. Un campo vacío se cierra al perder el foco.

El botón «?» filtra las misiones listas para entregar. Si no hay ninguna, avisa y conserva el seguimiento. Si entregas la última con el filtro activo, recupera la selección anterior. Otra pulsación o una recarga también restaura las misiones originales que sigan en el diario. Los cambios de seguimiento realizados durante el filtro no sustituyen su copia original.

Los avisos de objetivos y misiones al grupo están activos por defecto y se pueden desactivar. Baganator es opcional. La macro no se reescribe en combate, está limitada a 255 caracteres y requiere pulsación del jugador. No está validado con otros clientes ni con rastreadores alternativos.

Para problemas, adjunta la versión, los pasos para reproducirlos y la salida de `/qh debug` o `/qh trackerdiag`, revisando antes cualquier información que no quieras compartir.
