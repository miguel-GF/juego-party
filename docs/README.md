# Documentación de Juego Party

Esta carpeta contiene toda la planeación y las decisiones del proyecto.

## Beta jugable activa

La beta actual valida una experiencia de turismo caotico: atracciones,
recuerdos, boletos, eventos ligeros y un minijuego al final de cada ronda.
Las propiedades, rentas e impuestos pertenecen al prototipo anterior y no
deben volver al flujo activo sin una nueva decision de producto.

## Fuente de verdad actual

- [PRODUCT_SPEC.md](PRODUCT_SPEC.md): visión, alcance de la beta, reglas,
  experiencia de carga, arquitectura técnica, métricas y plan por fases.

Antes de implementar cualquier funcionalidad, una persona o IA debe leer
`PRODUCT_SPEC.md` completo e identificar la fase activa.

## Convención para documentos futuros

Los nuevos documentos de planeación deben guardarse en esta carpeta:

```text
docs/
  README.md
  PRODUCT_SPEC.md
  adr/
    ADR-0001-titulo-de-la-decision.md
  research/
    YYYY-MM-DD-tema.md
  playtests/
    YYYY-MM-DD-sesion.md
```

- `PRODUCT_SPEC.md` es la fuente canónica de producto.
- `adr/` contiene decisiones técnicas o de diseño que cambian la arquitectura.
- `research/` contiene investigación de mercado, competencia o tecnología.
- `playtests/` contiene resultados observables de pruebas con jugadores.
- No duplicar reglas entre documentos. Si una decisión cambia una regla, se
  actualiza primero `PRODUCT_SPEC.md`.

## Estado actual

El proyecto está en preproducción. La Fase 0 ya dejó el dominio, simulador y
esqueleto Flutter listos; la fase activa es **Fase 1 — Greybox local jugable**.
La app ya permite probar localmente el tablero 2.5D renderizado con Flame,
bots,
atracciones, recuerdos, boletos, eventos, minijuegos, resultados y revancha.
