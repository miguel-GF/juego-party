# ADR-0003: Renderer visual desacoplado por snapshots

- Estado: aceptada
- Fecha: 2026-07-31
- Alcance: tablero 2.5D, personajes, skins y futuros tableros

## Decisión

La máquina de reglas no dibuja directamente. Flutter construye un
`BoardVisualSnapshot` inmutable y lo envía a `CasillaCaosBoardGame`. Flame
consume ese snapshot mediante capas separadas:

1. `BoardVisualConfig`: geometría, camino lógico, colores y marcadores del
   tablero.
2. `IsometricProjection`: conversión pura de coordenadas lógicas a la cámara
   diagonal.
3. `BoardSceneRenderer`: orden de profundidad, caras laterales, sombras y
   podium.
4. `CharacterVisualRenderer`: contrato reemplazable para placeholders, sprites
   y skins.

## Razones

- Un tablero nuevo puede cambiar configuración y assets sin duplicar reglas.
- Un replay o servidor online puede producir snapshots para el mismo renderer.
- Las skins no alteran posición, economía, colisión ni puntuación.
- La proyección y el modelo visual pueden probarse sin arrancar Flame.
- La precarga de sprites y atlas puede añadirse al renderer sin tocar la UI.

## Consecuencias

La beta mantiene personajes dibujados con primitivas para validar legibilidad y
movimiento. Cuando exista arte final, se implementa otro
`CharacterVisualRenderer` y se conserva el contrato `skinId`; no se reescribe la
partida ni el dominio.
