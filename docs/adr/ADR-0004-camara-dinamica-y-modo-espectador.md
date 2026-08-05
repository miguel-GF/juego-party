# ADR-0004: Cámara dinámica opcional y modo espectador

- Estado: aceptada para prototipo
- Fecha: 2026-08-02
- Alcance: tablero local y futuro cliente online

## Problema

La composición 2.5D permite leer el tablero completo, pero mantiene la misma
distancia e importancia durante todo el turno. Los personajes y sus skins se
perciben como fichas pequeñas, y quien espera su turno tiene poca información
útil para consultar.

## Decisión

Se conservan dos presentaciones seleccionables durante la partida:

- **Cámara dinámica**, predeterminada: sigue a cualquier jugador activo y
  adapta el zoom a inicio, movimiento y resolución del turno.
- **Vista general**: conserva la composición fija original y muestra el tablero
  completo.

La cámara sólo consume snapshots visuales. No cambia posiciones, reglas,
economía ni autoridad de la partida. El jugador activo se identifica también
con un halo animado para no depender únicamente del zoom o del color.

Durante un turno ajeno se muestra por defecto el resumen del jugador humano. La
tira de participantes permite inspeccionar efectivo, patrimonio estimado,
posición, propiedades y efectos de cualquier participante.

## Secuencia visual del turno

1. **Turno**: zoom medio y viaje hacia el personaje activo.
2. **Movimiento**: seguimiento cercano mientras avanza por el camino.
3. **Resolución**: encuadre del personaje y su casilla durante al menos un
   segundo para que el resultado económico sea legible.
4. **Cambio de turno**: viaje interpolado hacia el siguiente participante.

Los eventos para todos fuerzan temporalmente la vista general detrás de su
tarjeta de presentación.

## Contrato visual

`BoardVisualSnapshot` transporta:

- `activePlayerId`
- `cameraMode`
- `cameraStage`

`BoardVisualPlayer` separa `characterId`, que define la identidad y silueta,
de `skinId`, que define detalles cosméticos. Los placeholders ya muestran
identidades y detalles diferentes; un atlas futuro podrá sustituirlos sin
cambiar este contrato.

El renderer interpola centro y zoom. El widget Flutter conserva el selector y
el estado del panel de inspección. Esto permite alimentar la misma presentación
desde la práctica local, servidor online, replay o modo accesible.

## Siguientes incrementos

1. Sustituir avatares primitivos por atlas con `idle`, lanzamiento, recorrido,
   aterrizaje, celebración y golpe.
2. Agregar efectos de casilla: flujo de monedas, compra, renta, protección y
   sabotaje.
3. Persistir la preferencia de cámara y respetar reducción de movimiento.
4. Medir legibilidad y mareo en dispositivos Android de referencia.

## Criterios de aceptación del prototipo

- La vista general original continúa disponible.
- La cámara sigue al jugador activo sin importar si es humano o bot.
- El zoom cambia entre espera, movimiento y resolución.
- Los resultados instantáneos permanecen visibles antes del cambio de turno.
- En turnos ajenos se puede inspeccionar dinero, patrimonio, posición y
  propiedades sin pausar la partida.
- Las pruebas existentes y las nuevas pruebas del contrato visual pasan.
