# Proyecto Casilla Caos — Especificación de producto y beta cerrada

> Nombre provisional. No utilizar “Turista”, “Monopoly” ni “Mario Party” como
> nombre comercial, identidad visual o texto promocional sin una revisión legal
> independiente.

| Campo | Valor |
|---|---|
| Estado | Especificación base para preproducción |
| Versión | 0.1.0 |
| Fecha | 2026-07-28 |
| Plataforma inicial | Android |
| Plataformas posteriores | iOS y web, condicionadas por validación |
| Jugadores | 2-4; diseñado y balanceado primero para 4 |
| Sesión objetivo | 8-12 minutos |
| Público inicial | Personas de 18-35 años en México y Latinoamérica |
| Equipo supuesto | 1 desarrollador full-time con apoyo parcial de arte, audio y QA |
| Meta del documento | Permitir que un equipo humano o una IA implemente la beta sin reinterpretar la visión |

## 0.1 Override de la beta jugable actual

La implementacion activa valida una fantasia de turista en un destino caotico,
no una economia de propiedades. Esta seccion tiene precedencia sobre las
reglas economicas historicas que permanezcan mas abajo como referencia.

- Seis rondas y un minijuego despues de cada ronda.
- Ocho atracciones coleccionables en cuatro zonas; todos pueden visitar las
  mismas atracciones.
- La puntuacion combina recuerdos y puestos de minijuego.
- Los boletos son el unico recurso: sirven para un atajo de 2 casillas por 2
  boletos.
- Los eventos pueden ayudar, recuperar al ultimo jugador o activar como maximo
  dos sabotajes estrategicos de hasta 2 boletos por partida.
- Ningun evento elimina recuerdos ni saca a un jugador de la partida.
- El objetivo de duracion es de 8-10 minutos.

Las secciones de compra, renta, patrimonio, insolvencia y premios monetarios
son historicas para el prototipo anterior; no forman parte del contrato beta
actual.

## 1. Resumen normativo

Las palabras **DEBE**, **NO DEBE**, **DEBERÍA** y **PUEDE** son requisitos:

- **DEBE / NO DEBE:** requisito obligatorio para la beta.
- **DEBERÍA:** se implementa salvo que exista una razón documentada.
- **PUEDE:** opcional y nunca debe bloquear la beta.

Casilla Caos es un party game móvil multijugador en el que 2-4 jugadores
recorren un tablero corto, compran negocios, cobran rentas y se atacan mediante
acciones de sabotaje. Cada dos rondas todos participan en un minijuego de
habilidad. La partida termina por rondas, no por eliminación, y gana quien
acumule el mayor patrimonio.

La hipótesis que se desea validar es:

> Una partida económica de 8-12 minutos, combinada con minijuegos y decisiones
> de sabotaje explícitas, genera diversión social, revancha, traición amistosa y
> deseo de jugar inmediatamente otra partida.

La beta no existe para validar monetización, live operations ni cantidad de
contenido. Existe para responder si el núcleo es divertido.

## 2. Visión del producto

### 2.1 Promesa al jugador

> Entra en segundos, compra negocios, sabotea a tus amigos, gana ventajas con
> habilidad y descubre quién construyó el mejor imperio en diez minutos.

### 2.2 Emociones objetivo

La experiencia DEBE producir, en este orden:

1. Comprensión inmediata: “sé qué debo hacer”.
2. Tensión ligera: “esa propiedad o ese minijuego pueden cambiar la partida”.
3. Traición amistosa: “me atacó a mí y ahora quiero devolvérsela”.
4. Remontada creíble: “todavía puedo ganar”.
5. Revancha: “otra partida y ahora sí te gano”.

No se busca frustración por esperas, configuración, descargas, eliminación
temprana ni ventajas compradas.

### 2.3 Pilares inmutables

1. **Jugar antes de configurar.** No se exige cuenta, tutorial largo, descarga
   inicial adicional ni selección compleja.
2. **Nadie queda fuera.** Todos juegan hasta el resultado final.
3. **Caos con límites.** Un evento puede cambiar posiciones, pero no borrar por
   sí solo todo el mérito de una partida.
4. **Interacción intencional.** El jugador puede elegir a quién atacar; no toda
   la “traición” proviene del azar.
5. **Habilidad legible.** Los minijuegos son simples, cortos y suficientemente
   justos entre dispositivos.
6. **Servidor autoritativo.** El cliente nunca decide dados, dinero, propiedad,
   premios o ganador.
7. **Primero diversión, después contenido y monetización.**

## 3. Alcance

### 3.1 Incluido en la beta cerrada

- Android.
- Inicio como invitado mediante identidad de dispositivo.
- Práctica inmediata contra 1-3 bots.
- Salas privadas mediante código.
- Partidas online de 2-4 personas; espacios vacíos cubiertos por bots.
- Un tablero de 16 casillas.
- Seis rondas.
- Ocho negocios agrupados en cuatro distritos.
- Compra, renta, patrimonio y pérdida de propiedades por insolvencia.
- Una casilla de sabotaje con selección de objetivo.
- Tres minijuegos todos contra todos.
- Reacciones/emotes predefinidos.
- Reconexión y sustitución temporal por bot.
- Telemetría de producto y errores.
- Herramientas internas para cambiar valores de balance sin recompilar.

### 3.2 Excluido explícitamente

- Chat de texto libre y chat de voz.
- Matchmaking ranked.
- Ligas, torneos y clanes.
- Casas, hoteles o múltiples niveles de mejora.
- Intercambio libre de propiedades.
- Subastas en tiempo real.
- Minijuegos 1v1 o por equipos.
- Pase de temporada, anuncios y compras.
- Energía, vidas o límites diarios.
- iOS, web, Steam y consolas.
- Más de un tablero.
- Más de tres minijuegos.
- Cuenta obligatoria, correo o contraseña.
- Descarga de código ejecutable desde el servidor.

Una IA o desarrollador NO DEBE agregar elementos excluidos “porque serán útiles
después”. Deben permanecer fuera hasta superar las puertas de validación.

## 4. Público y contexto de uso

### 4.1 Jugador primario

- Tiene teléfono Android de gama media o baja.
- Juega con amigos mediante llamada, presencialmente o compartiendo un código.
- Dispone de diez minutos, no de una hora.
- Conoce juegos de tablero populares, pero no desea leer un reglamento.
- Tolera azar si conserva decisiones y posibilidad de revancha.

### 4.2 Contextos principales

- Reunión presencial, cada persona con su teléfono.
- Grupo de amigos remoto.
- Partida de práctica individual.
- Sesión corta en transporte, descanso o fila.

### 4.3 Principios de accesibilidad

- Todas las acciones críticas deben funcionar con una mano.
- No depender únicamente del color; usar icono, forma y texto.
- Texto mínimo equivalente a 14 sp.
- Soportar reducción de movimiento y vibración desactivable.
- No usar tap masivo como medida principal de habilidad.
- Normalizar coordenadas y tiempos de los minijuegos entre resoluciones.
- Las instrucciones de un minijuego deben comprenderse en cinco segundos.

## 5. Reglas formales de Quick Play

### 5.1 Configuración

| Parámetro | Valor beta |
|---|---:|
| Jugadores | 2-4 |
| Asientos objetivo | 4; bots completan los vacíos |
| Rondas | 6 |
| Turnos por jugador | 6 |
| Minijuegos | Después de las rondas 2, 4 y 6 |
| Dinero inicial | 100 monedas |
| Bono al pasar por Inicio | 15 monedas |
| Tiempo máximo de decisión | 8 segundos |
| Duración objetivo | 8-12 minutos |
| Victoria | Mayor patrimonio al terminar la ronda 6 |

El orden inicial se determina en servidor. En cada ronda posterior, el primer
jugador rota una posición para reducir la ventaja de orden.

### 5.2 Tablero de 16 casillas

| Tipo | Cantidad | Comportamiento |
|---|---:|---|
| Inicio | 1 | Otorga bono al cruzarla; no al iniciar |
| Negocio | 8 | Comprar si está libre; pagar renta si tiene dueño |
| Evento | 2 | Ejecuta un evento limitado y transparente |
| Mercado | 1 | Otorga una elección entre dos beneficios pequeños |
| Impuesto | 1 | Cobra una cantidad fija, nunca porcentaje |
| Bono | 1 | Entrega monedas |
| Sabotaje | 1 | Permite elegir rival y robar una cantidad limitada |
| Descanso | 1 | Sin penalización; muestra contexto cultural breve |

Los ocho negocios forman cuatro distritos de dos negocios. El tablero y su
orden deben ser fijos durante las primeras pruebas para aislar el balance.

### 5.3 Valores económicos iniciales

Estos valores son configuración remota y no constantes de código:

| Distrito | Precio por negocio | Renta base |
|---|---:|---:|
| Barrio | 20 | 4 |
| Centro | 25 | 5 |
| Costa | 30 | 6 |
| Distrito premium | 35 | 7 |

Reglas:

- El jugador que posee ambos negocios de un distrito cobra 1.5 veces la renta,
  redondeada hacia arriba.
- La casilla Impuesto cobra 8 monedas.
- La casilla Bono entrega 10 monedas.
- Sabotaje roba 8 monedas a un rival elegido.
- Un jugador no puede elegir al mismo rival en dos sabotajes propios
  consecutivos.
- Un efecto individual no puede transferir más del 10% del dinero inicial.
- Los minijuegos entregan 16, 11, 7 y 4 monedas según posición.
- Con dos o tres jugadores se utilizan solamente los primeros premios
  correspondientes.
- Los minijuegos no cobran entrada y nunca quitan monedas.

### 5.4 Compra de negocio

1. El servidor resuelve el movimiento.
2. Si el negocio está libre y el jugador puede pagarlo, aparece una decisión
   de compra durante ocho segundos.
3. La opción predeterminada al vencer el tiempo es **No comprar**.
4. Si compra, el servidor descuenta y asigna la propiedad atómicamente.
5. Si está ocupado por otro jugador, el servidor cobra la renta.
6. El propietario no paga renta al caer en su negocio.

No existen hipotecas, mejoras, intercambios ni subastas en la beta.

### 5.5 Insolvencia sin eliminación

Si un jugador debe pagar más de lo que posee:

1. Paga todo su efectivo disponible.
2. Si queda saldo pendiente y posee negocios, el servidor devuelve al banco el
   negocio propio de menor precio; en empate, el adquirido primero.
3. Por cada negocio devuelto se considera cubierto su precio de compra hasta
   liquidar la deuda.
4. El acreedor recibe únicamente el dinero efectivamente pagado, no los
   negocios devueltos.
5. Si el jugador no tiene dinero ni propiedades, la deuda restante se perdona.
6. El jugador continúa jugando.

El propósito es conservar consecuencias económicas sin expulsar a nadie.

### 5.6 Eventos de beta

Sólo se permiten estos cuatro eventos, elegidos por servidor:

- **Buena propina:** recibe 8 monedas.
- **Gasto inesperado:** paga 6 monedas.
- **Negocio cerrado:** uno de tus negocios, elegido por servidor, no cobra la
  próxima renta; si no tienes negocios, recibe 3 monedas.
- **Inspección sorpresa:** el líder por patrimonio paga 5 monedas al banco.

Un evento no puede seleccionar el mismo resultado más de dos veces seguidas.

### 5.7 Casilla Mercado

El jugador elige en ocho segundos:

- Recibir 5 monedas.
- Protegerse del próximo sabotaje antes de terminar la ronda siguiente.

La opción predeterminada es recibir monedas.

### 5.8 Sabotaje y traición

Al caer en Sabotaje:

1. Se muestran los rivales, su dinero y patrimonio estimado.
2. El jugador elige un objetivo en ocho segundos.
3. Si no elige, el servidor selecciona al rival con mayor patrimonio que no
   viole la regla de objetivo consecutivo.
4. Se transfieren hasta 8 monedas, limitado al efectivo real del objetivo.
5. Ambos jugadores reciben una ventana de reacción/emote.

Esta es la mecánica principal para validar “traición amistosa”. La telemetría
debe registrar actor, objetivo, diferencia de posiciones y reacciones usadas.

### 5.9 Fin y desempate

Patrimonio:

```text
patrimonio = efectivo
           + suma(precio_de_compra_de_negocios)
           + 10 por cada distrito completo
```

Orden de desempate:

1. Mayor suma de posiciones obtenidas en minijuegos.
2. Mayor efectivo.
3. Posición compartida en beta; no se utiliza azar oculto.

La pantalla final debe mostrar cómo se calculó el patrimonio y ofrecer
**Revancha** como acción primaria.

## 6. Máquina de estados de la partida

Estados permitidos:

```text
LOBBY
  -> MATCH_LOADING
  -> ROUND_START
  -> TURN_START
  -> AWAIT_ROLL
  -> MOVING
  -> RESOLVING_TILE
  -> AWAIT_DECISION (opcional)
  -> TURN_END
  -> ROUND_END
  -> MINIGAME_PREP (rondas 2, 4 y 6)
  -> MINIGAME_PLAY
  -> MINIGAME_RESULTS
  -> ROUND_START | MATCH_RESULTS
  -> REMATCH_VOTE
  -> LOBBY | CLOSED
```

Requisitos:

- Sólo el servidor cambia el estado canónico.
- Toda transición tiene un plazo máximo.
- Toda orden del cliente incluye `matchId`, `playerId`, `turnNumber`,
  `commandId` idempotente y versión de protocolo.
- Órdenes tardías, duplicadas o pertenecientes a otro estado se rechazan.
- El cliente puede animar de forma predictiva, pero corrige contra el estado
  confirmado.

## 7. Minijuegos de la beta

Todos duran entre 15 y 25 segundos. Todos reciben una semilla del servidor y
producen un registro de entradas validable. El cliente NO DEBE enviar únicamente
un puntaje final.

### MG-01: Caza Monedas

- Aparecen objetivos dorados y rojos en posiciones normalizadas.
- Tocar dorado: +1.
- Tocar rojo: -1.
- Todos reciben la misma secuencia lógica; la disposición se adapta a la
  relación de aspecto manteniendo distancias equivalentes.
- El servidor valida semilla, orden, coordenadas, intervalos y tasa máxima de
  entradas.
- Duración: 20 segundos.
- Habilidad: reacción y precisión.

### MG-02: Memoria Relámpago

- Se muestra una cuadrícula 3x3 durante dos segundos.
- Se oculta y se solicita reproducir una secuencia.
- Se ejecutan cinco secuencias de dificultad creciente.
- Error: termina la secuencia actual, no todo el minijuego.
- El servidor conoce todas las secuencias por semilla y valida entradas.
- Duración máxima: 25 segundos.
- Habilidad: memoria visual.

### MG-03: Freno Perfecto

- Un indicador se mueve automáticamente sobre una barra.
- El jugador toca una vez por ronda para detenerlo dentro de una zona objetivo.
- Se juegan cinco rondas con velocidad y dirección variables.
- El puntaje depende de la distancia normalizada al centro.
- El servidor valida semilla, tiempo monotónico e imposibilidades físicas.
- Duración: 20 segundos.
- Habilidad: timing.

### 7.4 Contrato común de minijuego

Cada minijuego implementa:

```text
id
protocolVersion
contentPackVersion
supportedPlayers
durationMs
prepare(seed, players)
start(serverTime)
acceptInput(playerId, input)
validateInput(playerId, input)
computeScore(playerId)
rankPlayers()
dispose()
```

Debe existir un simulador sin renderizado que permita ejecutar partidas y
validaciones automáticamente.

### 7.5 Presentación de eventos para todos

Cuando una actividad requiera la atención de todos los jugadores, no se debe
mostrar como una tarjeta más debajo del tablero. La secuencia visible es:

1. Interrumpir brevemente el flujo del turno sin borrar el estado de la
   partida.
2. Oscurecer el tablero y mostrar en el centro una tarjeta llamativa con la
   etiqueta **EVENTO PARA TODOS**, el nombre del minijuego, un icono o imagen
   representativa y una instrucción de una frase.
3. Ejecutar una cuenta regresiva visible de tres segundos: 3, 2, 1.
4. Reemplazar el área del tablero por la arena del minijuego. La arena ocupa
   la pantalla disponible y no exige scroll vertical para jugar.
5. Mantener el cronómetro, puntuación e instrucciones dentro de esa arena.
6. Al terminar, mostrar el premio y devolver al jugador al tablero con una
   transición corta y explícita.

La primera beta implementa esta secuencia con una tarjeta e icono vectorial;
los iconos podrán sustituirse por ilustraciones o sprites sin cambiar el
contrato del evento. La cuenta regresiva no debe bloquear la carga de recursos:
el próximo minijuego se precarga durante turnos anteriores.

## 8. Experiencia de inicio y política “jugar antes de configurar”

### 8.1 Primer arranque

Secuencia:

1. Mostrar splash del sistema.
2. Abrir la pantalla principal interactiva.
3. Crear identidad local de invitado.
4. En paralelo: autenticar dispositivo, consultar salud del servidor, obtener
   manifiesto de contenido y enviar telemetría de arranque.
5. Habilitar siempre **Practicar** porque el contenido base está incluido.
6. Habilitar **Jugar con amigos** cuando la sesión online esté lista.

No se permite:

- Video o logotipo no saltable.
- Formulario de cuenta.
- Solicitud de notificaciones.
- Consentimiento de anuncios.
- Descarga obligatoria del tablero base.
- Carrusel de noticias.
- Más de una decisión antes de poder practicar.

### 8.2 Presupuestos de rendimiento

Medidos en build release, nunca debug:

| Métrica | Objetivo | Límite de rechazo |
|---|---:|---:|
| Arranque frío a pantalla interactiva, p50 | <= 2.0 s | > 3.0 s |
| Arranque frío, p95 en Android de referencia | <= 4.0 s | > 5.0 s |
| Reanudación desde segundo plano | <= 1.0 s | > 2.0 s |
| Menú a práctica | <= 2.0 s | > 3.0 s |
| Lobby listo a tablero | <= 3.0 s | > 5.0 s |
| Tablero a aviso/arena de minijuego precargado | <= 1.0 s | > 1.5 s |
| Imágenes estables | 60 FPS | < 55 FPS sostenidos |
| Descarga base Android | <= 80 MB | > 120 MB |
| Memoria durante partida | <= 250 MB | > 350 MB |

Dispositivo de referencia inicial: Android de gama media/baja con 4 GB de RAM.
La marca y modelo exactos se fijarán antes de la fase online y no se cambiarán
durante la beta.

### 8.3 Qué mostrar mientras ocurre trabajo de fondo

La aplicación no debe inventar una pantalla de carga larga. Mientras autentica
o descarga contenido opcional, el usuario puede:

- Iniciar práctica con bots.
- Probar individualmente un minijuego base.
- Leer una tarjeta breve de cultura o humor relacionada con el tablero.
- Cambiar ficha y emote.
- Revisar reglas en tarjetas de una frase.

Las tarjetas culturales son contenido del producto, no una excusa para ocultar
una descarga necesaria. La primera partida siempre debe poder comenzar con los
recursos incluidos en la app.

## 9. Arquitectura de contenido y carga

### 9.1 Paquete base incluido

Debe incluir:

- Pantalla principal y lobby.
- Tablero beta.
- Cuatro fichas.
- Tres minijuegos.
- Fuentes.
- Efectos de sonido esenciales.
- Una pista musical comprimida.
- Bots y reglas locales.

Esto garantiza práctica inmediata incluso sin conexión.

### 9.2 Paquetes de contenido futuro

Cada tablero o minijuego posterior se entrega como paquete versionado:

```text
content-pack/
  manifest.json
  atlas.webp
  animations.json
  audio/
  localization/
  checksum.sha256
```

Reglas:

- Cada paquete DEBERÍA pesar menos de 5 MB comprimido.
- Los recursos descargados se almacenan en caché persistente.
- La descarga admite reintento y continuación.
- Se verifica SHA-256 antes de activar.
- La activación es atómica: nunca se utiliza un paquete parcial.
- El servidor sólo elige minijuegos disponibles para todos los participantes.
- Durante lobby y turnos anteriores se precarga el próximo minijuego.
- Si no está listo al alcanzar el plazo, el servidor selecciona otro contenido
  listo; no bloquea la partida.
- Los paquetes remotos contienen datos y medios, no lógica ejecutable. Código
  nuevo de juego se entrega mediante actualización de la aplicación.

### 9.3 Manifiesto

Campos mínimos:

```json
{
  "manifestVersion": 1,
  "minimumClientVersion": "0.1.0",
  "packs": [
    {
      "id": "base_beta",
      "version": "1.0.0",
      "sizeBytes": 0,
      "sha256": "bundled",
      "required": true
    }
  ]
}
```

## 10. Stack técnico seleccionado

### 10.1 Cliente

- Flutter estable.
- Flame Engine para tablero y minijuegos 2D.
- Dart.
- Renderizado 2D con atlas WebP, partículas limitadas y audio comprimido.
- Persistencia local para configuración, identidad, manifiesto y caché.

Razones:

- Conocimiento previo indicado en el documento original.
- Una sola base para UI y juego.
- Flame soporta Android, iOS, web y escritorio.
- Flame permite precargar y cachear imágenes.
- Flutter permite medir tamaño y diferir componentes en Android/web.
- El MVP 2D no exige las capacidades ni el peso operativo de Unity.

La carga rápida depende principalmente del presupuesto de assets, precarga y
diseño del flujo, no de mostrar una pantalla de espera.

### 10.2 Servidor

- Nakama open source.
- PostgreSQL.
- Runtime autoritativo escrito en TypeScript/JavaScript.
- WebSocket para presencia, salas y partida.
- Docker Compose en desarrollo.
- Una región cercana a México para beta.

Nakama se selecciona porque dispone de SDK Dart/Flutter y servicios integrados
de autenticación, presencia, grupos/parties, matchmaking, almacenamiento y
partidas en tiempo real. Evita construir prematuramente varios microservicios.

### 10.3 Servicios auxiliares

- Firebase Crashlytics para fallos móviles.
- Firebase Analytics o PostHog para eventos de producto; seleccionar uno antes
  de instrumentar, no ambos.
- Almacenamiento de objetos/CDN para paquetes futuros.
- Remote Config o una tabla protegida de Nakama para balance.

### 10.4 Alternativas rechazadas para la beta

| Opción | Decisión |
|---|---|
| Firebase Realtime DB como servidor de partida | Rechazada: útil para datos, no sustituye una simulación autoritativa de minijuegos |
| Unity | Rechazada para MVP: mayor peso y complejidad de proyecto sin necesidad 3D |
| Godot | Viable, pero obliga a abandonar experiencia Flutter y duplica trabajo de UI/servicios |
| Defold | Excelente alternativa de rendimiento y Live Update; reservar como plan B |
| Phaser + wrapper web | Rechazada para MVP móvil: mayor dependencia del WebView y comportamiento por dispositivo |

### 10.5 Puerta técnica para conservar Flutter

Al terminar la fase de prototipo se ejecutará una prueba release en el
dispositivo de referencia. Sólo se reconsiderará Defold si ocurre alguna:

- Arranque frío p95 superior a cinco segundos después de perfilar.
- Menos de 55 FPS sostenidos con los tres minijuegos base.
- Memoria superior a 350 MB sin fuga identificable.
- Paquete base superior a 120 MB principalmente por runtime, no por assets.

No se cambia de motor por intuición; se cambia únicamente con mediciones.

Referencias:

- Flame, plataformas: <https://docs.flame-engine.org/latest/flame/platforms.html>
- Flame, carga y caché de imágenes: <https://docs.flame-engine.org/latest/flame/rendering/images.html>
- Flutter, componentes diferidos: <https://docs.flutter.dev/perf/deferred-components>
- Flutter, medición de tamaño: <https://docs.flutter.dev/perf/app-size>
- Nakama, SDK Dart/Flutter: <https://heroiclabs.com/docs/nakama/client-libraries/dart/>
- Nakama, backend: <https://heroiclabs.com/docs/nakama/>
- Defold Live Update, alternativa: <https://defold.com/manuals/live-update/>

## 11. Arquitectura lógica

```text
Flutter UI
  ├── Inicio / lobby / resultados
  ├── Estado local y caché
  └── Flame Game
       ├── Tablero
       ├── Minijuegos
       └── Animación predictiva
            │
            │ intents + inputs / WebSocket
            ▼
Nakama authoritative match
  ├── Máquina de estados
  ├── RNG con semilla
  ├── Economía y propiedades
  ├── Validación de minijuegos
  ├── Bots
  └── Reconexión
            │
            ├── PostgreSQL: perfiles y resultados
            ├── Analytics/Crashlytics
            └── CDN: paquetes opcionales
```

El cliente expresa intenciones; el servidor produce hechos.

La escena visual sigue un límite explícito dentro del cliente: Flutter adapta el
estado de partida a un `BoardVisualSnapshot`; Flame consume ese snapshot sin
conocer economía, turnos ni autoridad. `BoardVisualConfig` define el tablero,
`IsometricProjection` convierte coordenadas lógicas, `BoardSceneRenderer` dibuja
las capas 2.5D y `CharacterVisualRenderer` permite cambiar placeholders por
sprites o skins. Esta frontera debe mantenerse para soportar replays, tableros
descargables y servidor autoritativo sin duplicar reglas.

Ejemplo:

```text
Cliente: BUY_PROPERTY(propertyId, commandId)
Servidor: valida turno, saldo y disponibilidad
Servidor: PROPERTY_PURCHASED(playerId, propertyId, newBalance)
Clientes: animan el hecho confirmado
```

## 12. Modelo de dominio mínimo

### 12.1 MatchState

```text
matchId
protocolVersion
status
seed
roundNumber
turnNumber
activePlayerId
turnDeadline
players[]
board
eventHistory[]
minigameState?
createdAt
updatedAt
```

### 12.2 PlayerState

```text
playerId
seat
displayName
isBot
isConnected
position
cash
propertyIds[]
completedDistricts[]
protectedUntilRound?
lastSabotageTargetId?
minigamePlacements[]
totalMinigamePlacementPoints
```

### 12.3 PropertyState

```text
propertyId
districtId
price
baseRent
ownerPlayerId?
acquiredTurn?
rentDisabledUntilTurn?
```

### 12.4 Commands

```text
ROLL_REQUEST
BUY_PROPERTY
DECLINE_PROPERTY
CHOOSE_MARKET_REWARD
CHOOSE_SABOTAGE_TARGET
MINIGAME_READY
MINIGAME_INPUT_BATCH
SEND_REACTION
REQUEST_REMATCH
```

### 12.5 Events

```text
MATCH_STARTED
DICE_ROLLED
PLAYER_MOVED
TILE_RESOLVED
PROPERTY_OFFERED
PROPERTY_PURCHASED
RENT_PAID
PROPERTY_REPOSSESSED
SABOTAGE_RESOLVED
ROUND_COMPLETED
MINIGAME_SELECTED
MINIGAME_STARTED
MINIGAME_RANKED
MATCH_COMPLETED
PLAYER_DISCONNECTED
PLAYER_RECONNECTED
BOT_TAKEOVER
```

## 13. Red, reconexión y autoridad

- No existe host jugador; la partida vive en servidor.
- El dado se genera en servidor mediante RNG sembrado.
- El servidor conserva un log compacto de eventos para diagnóstico.
- Al desconectarse, un bot toma las decisiones cuando vence el plazo actual.
- El jugador puede recuperar su asiento al reconectar antes del resultado.
- Un cliente que reconecta recibe snapshot completo más número de evento.
- Las operaciones económicas son idempotentes.
- El reloj de interfaz se deriva de tiempo de servidor y tolera latencia.
- El cliente no puede pausar una partida online.
- Si el servidor pierde la partida, se marca como `aborted` y no produce
  resultados; la beta registra el incidente.

Objetivos beta:

| Métrica | Objetivo |
|---|---:|
| Partidas sin desincronización | >= 98% |
| Partidas completadas | >= 85% |
| Reconexión exitosa dentro de 10 s | >= 90% |
| Latencia de acción de tablero p95 | <= 300 ms |
| Sesiones sin crash | >= 99.5% |

## 14. Bots

Los bots son parte obligatoria del producto, no una herramienta temporal.

Niveles beta: uno solo.

Comportamiento:

- Compra si conservará al menos 15 monedas, excepto si completa distrito.
- Elige sabotaje contra el líder por patrimonio permitido.
- Elige protección si está primero; de otro modo elige monedas.
- Simula habilidad de minijuego desde una distribución reproducible por semilla.
- Responde después de 400-900 ms para no parecer instantáneo.

Los bots deben poder ejecutar 10,000 partidas sin renderizado para revisar:

- Duración lógica.
- Dinero promedio por ronda.
- Frecuencia de distritos completos.
- Cambios de líder.
- Reposesiones.
- Diferencia de patrimonio final.

## 15. Telemetría y preguntas de validación

### 15.1 Eventos obligatorios

```text
app_started
home_interactive
guest_session_ready
practice_started
lobby_created
lobby_joined
match_started
round_started
turn_completed
property_offered
property_bought
sabotage_targeted
reaction_sent
minigame_started
minigame_completed
player_disconnected
player_reconnected
match_completed
rematch_requested
rematch_started
app_error
content_pack_started
content_pack_ready
```

Cada evento incluye versión de cliente, versión de reglas, dispositivo, tipo de
red y `matchId` anonimizado cuando corresponda.

### 15.2 Encuesta posterior opcional

Después de la segunda partida, no de la primera:

1. ¿Qué tan divertida fue? 1-5.
2. ¿Sentiste que todavía podías ganar cerca del final? Sí/No.
3. ¿Hubo un momento en que quisiste vengarte de otro jugador? Sí/No.
4. ¿Jugarías otra partida ahora? Sí/No.
5. Campo libre opcional.

### 15.3 Criterios de diversión para avanzar

Con mínimo 20 testers objetivo y 50 partidas:

- >= 80% termina la partida.
- Mediana de duración entre 8 y 12 minutos.
- >= 60% inicia o solicita revancha en la misma sesión.
- Diversión promedio >= 4.0/5.
- >= 50% reporta un momento de traición o venganza.
- >= 70% afirma que entendió cómo ganar después de una partida.

Si falla la revancha o diversión, no se agregan minijuegos. Se modifica el loop.

## 16. Plan por fases

Las fechas son estimaciones para un desarrollador full-time. En trabajo parcial
deben multiplicarse aproximadamente por 2-3. Las puertas de salida importan más
que el calendario.

### Fase 0 — Fundamentos y prueba técnica (semana 1)

Entregables:

- Repositorio y CI.
- Proyecto Flutter/Flame vacío.
- Nakama + PostgreSQL en Docker Compose.
- Build Android release en dispositivo.
- Instrumentación de tiempo de arranque.
- Simulador de reglas Dart sin renderizado.
- Registro de decisiones arquitectónicas.

Puerta:

- Inicio interactivo <= 3 s p50 en dispositivo de referencia.
- Cliente autentica invitado en Nakama.
- Test automático ejecuta una partida completa de bots.

No construir arte final.

### Fase 1 — Greybox local jugable (semanas 2-5)

Entregables:

- Tablero fijo.
- Reglas económicas completas.
- Seis rondas.
- Bots.
- Sabotaje.
- Tres minijuegos.
- Resultado y revancha local.
- Sonido provisional.

Puerta:

- Cero bloqueos en 100 partidas simuladas.
- Una partida local completa en menos de 12 minutos.
- Transición tablero/minijuego <= 1.5 s.
- Prueba informal interna confirma comprensión sin explicación verbal extensa.

No construir cuentas, tienda o matchmaking.

### Fase 2 — Validación presencial de diversión (semanas 6-7)

Entregables:

- Build distribuible.
- Protocolo de prueba.
- Sesiones observadas con 20 personas.
- Registro de abandonos, dudas, risas, ataques y revancha.
- Informe de balance y decisión continuar/cambiar/detener.

Puerta:

- Cumplir los criterios de la sección 15.3 o documentar un cambio concreto y
  repetir la prueba.

No iniciar multijugador online si el loop local no genera revancha.

### Fase 3 — Vertical slice online (semanas 8-13)

Entregables:

- Partida autoritativa Nakama.
- Sala por código.
- 2-4 dispositivos.
- Bots para espacios y desconexiones.
- Snapshot/reconexión.
- Validación de entradas de minijuegos.
- Telemetría completa.
- Pruebas de red degradada.

Puerta:

- 100 partidas automáticas cliente-servidor.
- >= 98% sin desincronización.
- Reconexión funcional.
- Ninguna economía decidida en cliente.
- Inicio y transiciones dentro del presupuesto.

### Fase 4 — Alpha cerrada (semanas 14-19)

Entregables:

- Dirección visual provisional coherente.
- Tutorial contextual saltable.
- Emotes.
- Panel interno de configuración.
- Distribución a 50-100 testers.
- Privacidad, términos y reporte básico de fallos.

Puerta:

- >= 85% de partidas terminadas.
- >= 99.5% sesiones sin crash.
- >= 50% de testers juega en más de un día.
- Revancha >= 50%.
- No existe un minijuego con ventaja estadística fuerte por modelo de teléfono.

### Fase 5 — Beta cerrada de decisión (semanas 20-24)

Entregables:

- 200-500 testers invitados.
- Una región de servidor estable.
- Balance remoto.
- Soporte y tablero de métricas.
- Cohortes de jugadores nuevos.
- Informe final de continuar, pivotar o detener.

Criterios orientativos:

- D1 >= 25%.
- D7 >= 10%.
- >= 2 partidas por sesión.
- Partidas completadas >= 85%.
- Mediana de sesión >= 15 minutos.
- Revancha >= 55%.

La beta se considera exitosa si demuestra diversión social y repetición. No se
requiere monetización.

### Fase 6 — Sólo después de beta exitosa

Orden recomendado:

1. Segundo tablero.
2. Dos minijuegos adicionales.
3. Amigos e invitaciones persistentes.
4. iOS.
5. Progresión cosmética.
6. Tienda cosmética.
7. Matchmaking público.
8. Temporadas.

Ranked, chat de voz y equipos permanecen fuera hasta contar con población,
moderación y operaciones suficientes.

## 17. Estrategia de pruebas

### 17.1 Unitarias

- Cálculo de renta y patrimonio.
- Distritos completos.
- Insolvencia y reposición.
- Límites de sabotaje.
- Rotación de orden.
- Timers y valores predeterminados.
- Idempotencia.
- Desempates.

### 17.2 Simulación

- 10,000 partidas de bots por configuración.
- Semillas reproducibles.
- Reporte CSV de economía y resultados.
- Alerta si el primer lugar tras ronda 2 gana más del 65% de partidas.
- Alerta si un jugador queda sin efectivo antes de ronda 3 en más del 20%.

### 17.3 Integración

- Cuatro clientes contra un servidor local.
- Duplicación y reordenamiento de mensajes.
- Pérdida de conexión.
- Reanudación con snapshot.
- Cliente con versión incompatible.
- Paquete corrupto.

### 17.4 Dispositivos

Mínimo:

- Android gama baja de referencia.
- Android gama media.
- Android con relación de aspecto alta.
- Tablet opcional, sin bloquear beta.

## 18. Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El azar hace sentir inútil la estrategia | Limitar transferencias y medir cambios de líder |
| El líder recibe ataques constantes | Protección de Mercado y restricción de objetivo repetido |
| Poca traición real | Sabotaje con elección explícita y telemetría |
| Minijuegos injustos por hardware | Evitar tap masivo, normalizar entradas y comparar por dispositivo |
| Partida tarda demasiado | Timers de 8 s, animaciones cortas y decisiones predeterminadas |
| Partida se siente vacía | Bots, reacciones y eventos limitados |
| Flutter no cumple rendimiento | Puerta técnica medida y plan B Defold |
| Trampa del cliente | Estado autoritativo y logs de entrada |
| Scope creep | Lista de exclusión y puertas por fase |
| Confusión con marcas existentes | Nombre, arte y reglas con identidad propia |

## 19. Contrato para IA o equipo implementador

Antes de trabajar, toda IA o desarrollador DEBE:

1. Leer este documento completo.
2. Identificar la fase activa y su puerta de salida.
3. No implementar trabajo de fases posteriores.
4. Mantener reglas de dominio separadas del renderizado.
5. Escribir pruebas para toda mutación económica.
6. Tratar al servidor como única autoridad online.
7. Registrar decisiones que cambien arquitectura o reglas en `docs/adr/`.
8. Mantener valores de balance en configuración versionada.
9. Medir builds release en dispositivo; no usar debug para rendimiento.
10. Actualizar esta spec si un experimento cambia una regla aceptada.

Definición de terminado para una funcionalidad:

- Comportamiento observable implementado.
- Pruebas correspondientes aprobadas.
- Telemetría agregada.
- Manejo de timeout/desconexión si aplica.
- Sin introducir una espera bloqueante fuera de presupuesto.
- Documentación mínima actualizada.

## 20. Dirección visual provisional y decisiones abiertas

### 20.1 Dirección visual fijada para Fase 1

El juego utilizará una dirección **2.5D estilizada**, implementada como
renderizado 2D en Flame:

- Cámara fija diagonal/isométrica; no se utilizará un mundo 3D real en la beta.
- Profundidad simulada mediante sombras, capas, elevación de fichas, partículas
  y pequeñas animaciones de escala.
- Tablero compacto tipo diorama con casillas grandes, legibles y originales.
- Fichas caricaturescas con silueta, color de equipo y sombra proyectada.
- Paleta luminosa, formas redondeadas, contornos suaves y alto contraste.
- Negocios representados por pequeños íconos/edificios, no por texto diminuto.
- Minijuegos con el mismo lenguaje de color, pero en arenas independientes.
- Cultura latinoamericana presente en lugares, objetos, humor y ambientación,
  sin depender de estereotipos.

En la primera beta las fichas son placeholders circulares para validar reglas y
legibilidad. La evolución prevista es reemplazarlas por personajes 2.5D con
ancla de movimiento, sombra y estados de animación compartidos. El personaje
debe conservar una silueta reconocible incluso con efectos y en pantallas
pequeñas.

El estilo principal **no será pixel art**. El pixel art se descarta para la beta
porque reduce la legibilidad en teléfonos pequeños, complica la escala entre
resoluciones y no aporta una diferenciación suficiente frente a juegos retro
genéricos. Podrán utilizarse pequeños acentos pixelados en emotes o efectos si
encajan con la identidad final.

La Fase 1 no necesita arte final. El greybox utilizará polígonos, círculos,
rectángulos, sombras simples y colores de distrito; la arquitectura visual debe
permitir reemplazar cada placeholder por un sprite final sin cambiar las reglas.

### 20.2 Decisiones que siguen abiertas

Estas decisiones no bloquean el greybox:

- Nombre comercial definitivo.
- Tema exacto: negocios urbanos, turismo original o mercados latinoamericanos.
- Personajes y fichas finales.
- Música y voz.
- Modelo de monetización posterior.
- Países del soft launch después de México.

### 20.3 Personajes, skins y monetización posterior

Las skins son una vía válida de ingresos **después** de demostrar diversión y
retención; no forman parte del objetivo de la Fase 1 ni deben retrasar la
prueba. El modelo previsto es cosmético:

- Una skin cambia apariencia, colores, accesorios, animaciones o efectos, pero
  nunca velocidad, probabilidad, dinero, alcance ni puntuación.
- Propiedad y equipamiento se modelan por separado del jugador y de las reglas:
  `characterId`, `skinId`, `skinVersion` y `ownedCosmetics`.
- El servidor será la autoridad sobre propiedad y compras cuando exista juego
  online; el cliente sólo presenta el recurso validado.
- La tienda no se construye antes de la beta. Primero se valida que el loop
  genere partidas terminadas y revancha sin incentivos de pago.
- No se usarán ventajas de pago, cajas opacas ni ofertas que bloqueen el juego
  base.

Ninguna decisión estética debe copiar el tablero, nombres, personajes, símbolos
o presentación distintiva de una marca existente.

## 21. Resultado esperado de la beta

Al finalizar, el equipo debe poder responder con datos:

1. ¿La gente entiende el juego en una partida?
2. ¿La partida termina en 8-12 minutos?
3. ¿El sabotaje genera traición divertida o enojo?
4. ¿Los minijuegos permiten remontar sin invalidar la estrategia?
5. ¿Los jugadores piden revancha?
6. ¿El cliente abre y entra a jugar sin fricción?
7. ¿El multijugador permanece sincronizado en condiciones móviles reales?
8. ¿Existe evidencia suficiente para financiar más contenido?

Si las respuestas 3, 5 y 6 no son positivas, agregar más contenido no resuelve
el problema central.
