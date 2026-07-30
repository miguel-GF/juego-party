# ADR-0001: Arquitectura reemplazable por contratos

- Estado: aceptada
- Fecha: 2026-07-28
- Alcance: Fase 0

## Contexto

La beta necesita práctica local, un servidor autoritativo Nakama y una capa
visual Flutter/Flame. El motor visual y el transporte pueden cambiar si las
mediciones de la puerta técnica lo exigen. El núcleo de reglas también debe
poder ejecutarse sin renderizado para simulación, bots, pruebas y balance.

## Decisión

Se separa el proyecto en capas con dependencias dirigidas hacia contratos:

```text
Flutter + Flame                 presentación
        │
        ▼
MatchSimulatorFactory           contrato de composición
        │
        ├── LocalMatchSimulator  core local para práctica y simulación
        └── NakamaMatchAdapter   implementación futura autoritativa online
        │
        ▼
game_domain                     modelos, configuración y PlayerStrategy puros
```

- `packages/game_domain` no importa Flutter, Flame, Nakama, IO ni reloj real.
- `packages/game_core` implementa reglas y bots sobre los contratos del dominio.
- La UI recibe una `MatchSimulatorFactory`; no conoce la clase concreta del
  simulador.
- Las decisiones de compra, mercado, sabotaje y minijuego son una
  `PlayerStrategy`. Pueden implementarse como bot, input humano, replay o
  adaptador remoto.
- El RNG del simulador es una abstracción con semilla reproducible. No se usa
  como seguridad; la autoridad online deberá generarlo en Nakama.
- El balance vive en `GameConfig`, que puede cargarse después desde una fuente
  versionada o remota sin cambiar el algoritmo.
- Flame se limita al adaptador de presentación. No se permite que componentes
  visuales muten efectivo, propiedades, dados, premios o ganador.

## Consecuencias

La sustitución del motor local, Flame o Nakama queda acotada a una composición
y a un adaptador. A cambio, cada adaptador debe convertir sus datos al modelo
de dominio y respetar sus invariantes. No se promete que una implementación
online sea un simple reemplazo binario: requiere además autoridad de servidor,
protocolos, reconexión e idempotencia.

## Reglas para futuras decisiones

1. Una dependencia de infraestructura sólo puede entrar por un adaptador.
2. Las reglas nuevas se prueban primero en `game_core` sin renderizado.
3. Los cambios de arquitectura o autoridad se registran en `docs/adr/`.
4. Si se cambia el core, se conserva el contrato o se documenta una versión
   nueva y el plan de migración.
