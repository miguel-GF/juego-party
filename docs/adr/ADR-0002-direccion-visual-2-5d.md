# ADR-0002: Dirección visual 2.5D estilizada

- Estado: aceptada provisionalmente para Fase 1
- Fecha: 2026-07-29
- Alcance: greybox y beta visual

## Decisión

Casilla Caos se dibujará como un juego 2D con apariencia 2.5D: cámara diagonal
fija, capas, sombras y animaciones que simulan profundidad. No se utilizará un
escenario 3D real para la beta y el pixel art no será el estilo principal.

## Razones

- Conserva el rendimiento y el arranque rápido objetivo.
- Mantiene la compatibilidad con Flame y Flutter.
- Permite leer mejor casillas, dinero, objetivos y botones en pantallas pequeñas.
- Hace posible sustituir geometría de greybox por sprites sin reescribir reglas.
- Da una identidad más propia que una colección de sprites retro genéricos.
- Reduce la complejidad de cámaras, iluminación, materiales y carga de modelos 3D.

## Reglas de implementación

- El tablero debe tener una cuadrícula lógica separada de su posición visual.
- Toda ficha debe tener sombra y un color/símbolo redundante de identificación.
- Una ficha circular de greybox puede evolucionar a personaje 2.5D sin cambiar
  su ancla lógica, colisión ni máquina de estados.
- Las skins futuras son recursos cosméticos separados del identificador del
  jugador y no pueden modificar reglas, economía o puntuación.
- No colocar información importante sólo en profundidad o color.
- Usar atlas WebP y animaciones cortas; evitar fondos transparentes gigantes.
- Los placeholders de Fase 1 se dibujan con primitives de Flame.
- El arte final debe reemplazar recursos, no cambiar la máquina de estados.

## Consecuencia

La Fase 1 puede comenzar inmediatamente con un tablero atractivo como
greybox: casillas coloreadas, íconos, fichas circulares, movimiento interpolado,
rebote al caer y partículas simples. El arte de personajes, edificios y
minijuegos se decidirá después de validar el loop. La tienda y las skins sólo
se activarán después de esa validación y permanecerán fuera de la beta local.
