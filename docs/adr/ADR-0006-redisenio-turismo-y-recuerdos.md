# ADR-0006: Rediseño de turismo, recuerdos y minijuegos

## Estado

Aceptado para la beta jugable.

## Contexto

El prototipo combinaba minijuegos cortos con compra de negocios, rentas,
impuestos y patrimonio. Esa economía hacía que el tablero se sintiera más
parecido a un juego inmobiliario que a una vacación caótica, y agregaba carga
mental entre minijuegos.

## Decisión

La experiencia se centra en recorrer un destino y construir un pasaporte:

- Las propiedades se convierten en atracciones coleccionables.
- Todos los jugadores pueden visitar las mismas atracciones.
- Los sets de atracciones otorgan puntos de recuerdos.
- Los boletos son el único recurso y permiten un atajo sencillo.
- Hay un minijuego al final de cada ronda.
- Los eventos son mayormente positivos o de recuperación.
- Puede haber como máximo dos sabotajes estratégicos por partida; solo afectan
  boletos o movimiento, nunca recuerdos permanentes.
- La victoria combina puntos de recuerdos y puntos de minijuego.

## Consecuencias

La regla es más fácil de explicar y conecta directamente el tablero con los
minijuegos. Se pierde parte de la profundidad económica del prototipo anterior,
pero se gana ritmo, claridad temática y mejores oportunidades de remontada.

El simulador sin renderizado y la interfaz local deben consumir los mismos
contratos de dominio para que los resultados de balance sean comparables con la
partida visual.
