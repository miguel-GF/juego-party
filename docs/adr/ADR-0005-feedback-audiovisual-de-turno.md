# ADR-0005: Feedback audiovisual de turno

- Estado: aceptada para prototipo
- Fecha: 2026-08-03
- Alcance: partida local y contrato visual reutilizable online

## Problema

Los resultados de una casilla se comunicaban principalmente con texto. Dados,
compras, rentas, bonos y sabotajes modificaban correctamente la partida, pero
no producían un momento audiovisual reconocible.

## Decisión

Cada turno separa ahora cuatro momentos visibles:

1. lanzamiento animado del dado;
2. recorrido del avatar con sonido por paso;
3. reacción cosmética de los participantes implicados;
4. tarjeta y efecto de resolución durante 1.5 segundos.

El snapshot visual puede transportar un `BoardSceneEffect` con secuencia, tipo,
origen, destino y cantidad. También transporta una `BoardAvatarReaction` por
jugador. Estos datos no modifican reglas ni economía; representan visualmente
un resultado ya confirmado.

## Audio provisional

El prototipo genera una pista musical y ocho efectos PCM WAV en memoria. Esto
permite probar ritmo y legibilidad sonora sin incorporar archivos de terceros o
tomar decisiones prematuras sobre la identidad musical final.

El audio:

- puede silenciarse durante la partida;
- se pausa cuando la aplicación deja de estar activa;
- nunca bloquea el turno si el dispositivo no puede reproducirlo;
- está encapsulado para sustituirse por archivos producidos profesionalmente.

## Criterios de aceptación

- El dado tiene una fase visual anterior al movimiento.
- Ganancias, pagos y sabotajes muestran dirección de monedas o impacto.
- Protección y celebraciones tienen efectos distintos.
- El avatar expresa felicidad, molestia, sorpresa o protección.
- Cada resultado muestra título, explicación y cantidad cuando corresponde.
- Existen música y sonidos provisionales sin recursos con licencia externa.
- El usuario puede silenciar todo el audio.
