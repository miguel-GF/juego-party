# Operación completa · Casilla Caos (juego_party)

Cómo levantarlo, sus variables y secretos, servicios conectados y cómo publicarlo. Vigente al **14-dic-2026**.

> **Aquí no hay secretos.** Cada variable dice *dónde vive* su valor. Nunca pegues valores reales en este archivo.

## 1. Qué es

Party game móvil multijugador: tablero 2.5D con Flame, bots, negocios, sabotaje, mercado y minijuegos (Fase 1 jugable en local).

**Tecnología:** Flutter + Flame; servidor multijugador Nakama + Postgres en `infra/` (Docker).

## 2. Levantar en tu PC

Flutter **3.44.8** fijado en `.fvmrc`. Siempre con FVM (ver `C:\laragon\www\GUIA_FVM_PARA_IAS.md`):

```powershell
fvm flutter --version        # debe decir 3.44.8
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run              # en un emulador o celular conectado
```

Multijugador local: `cd infra` y `docker compose up` (Nakama + Postgres).

## 3. Variables de entorno y secretos

**`infra/.env`:** `NAKAMA_IMAGE`, `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` (**secreto**).

## 4. Servicios externos y accesos

| Servicio | Para qué |
|---|---|
| Nakama + Postgres (Docker) | Multijugador |
| GitHub | Código (`miguel-GF/juego-party`); CI `ci.yml` |

## 5. Publicar

Especificación y planes en `docs/`. Publicación en tiendas pendiente.

## 6. Notas

- Los archivos reales `.env` / `.dev.vars` nunca se versionan; los respaldos `.zip` fechados y las bases locales tampoco.

