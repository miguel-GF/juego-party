# Casilla Caos

Party game móvil multijugador. La implementación sigue la [especificación de
producto](docs/PRODUCT_SPEC.md) y actualmente cuenta con una Fase 1 jugable
en local: un tablero 2.5D renderizado con Flame, bots, negocios, sabotaje, mercado y un primer
minijuego. Los eventos para todos usan aviso central, cuenta regresiva y una
arena sin scroll; los personajes y skins cosméticas quedan como evolución
posterior al test de diversión.

## Estructura

- `packages/game_domain`: modelos, configuración y contratos sin dependencias
  de UI o infraestructura.
- `packages/game_core`: simulador local, reglas y bots deterministas.
- `lib`: composición Flutter/Flame y presentación del greybox jugable.
- `infra`: Nakama y PostgreSQL para desarrollo local.
- `docs/adr`: decisiones que preservan la reemplazabilidad de componentes.

## Comandos

```powershell
flutter pub get
flutter analyze
flutter test

Push-Location packages/game_domain
dart pub get
dart test
Pop-Location

Push-Location packages/game_core
dart pub get
dart test
Pop-Location
```

El simulador de reglas se puede ejecutar sin dispositivo ni renderizado porque
vive en `packages/game_core`.

Para Nakama y PostgreSQL, consulta [`infra/README.md`](infra/README.md).
