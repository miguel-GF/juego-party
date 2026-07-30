# Entorno local de Nakama

Este entorno es exclusivo para desarrollo. Las credenciales del archivo
`.env.example` no deben reutilizarse en staging ni producción.

```powershell
Copy-Item infra/.env.example infra/.env
docker compose --env-file infra/.env -f infra/docker-compose.yml up -d
```

Servicios:

- Nakama API: `http://127.0.0.1:7350`
- Nakama consola: `http://127.0.0.1:7351`
- PostgreSQL: `127.0.0.1:5432`

Para detener el entorno sin eliminar datos:

```powershell
docker compose --env-file infra/.env -f infra/docker-compose.yml down
```

El volumen `postgres_data` sólo se elimina de forma explícita cuando se quiera
reiniciar la base local.
