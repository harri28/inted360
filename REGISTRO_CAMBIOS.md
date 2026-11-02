# Registro de cambios — proyecto `inted`

Bitácora de cambios a partir de la separación de este proyecto respecto de `structure` / `ss_gestion`.
Entrada más reciente arriba. Formato de fecha: `AAAA-MM-DD`.

---

## 2026-11-02 — Dominio `inted360.com` (ALLOWED_HOSTS)

**Contexto:** se da de alta el dominio `inted360.com` (Hostinger) apuntando al VPS `161.132.4.82`.
DNS ya verificado y propagado: `inted360.com` y `www.inted360.com` → `161.132.4.82`.
La configuración DNS en Hostinger ya estaba correcta (A `@` + CNAME `www`); no requirió cambios.

**Cambios en el repo:**
- `config/settings.py` → se agregó `inted360.com,www.inted360.com` al default de `ALLOWED_HOSTS`
  (con esto `CSRF_TRUSTED_ORIGINS` suma automáticamente las variantes https).
- `.env` y `.env.example` → `ALLOWED_HOSTS` incluye el nuevo dominio.

**Pendiente (fuera de este repo — en el VPS):**
- Desplegar el proyecto `inted` en el VPS (dir propio, servicio systemd en puerto distinto al 8000
  que usa `ssgestion`, p.ej. 8001; base `inted`).
- Bloque `server` de nginx para `inted360.com`/`www` → proxy al puerto del servicio.
- Certificado SSL con certbot para `inted360.com` y `www.inted360.com`.
- `.env` de producción del VPS debe fijar `DB_NAME=inted` y `ALLOWED_HOSTS` con el dominio.

---

## 2026-11-01 — Desconexión de `ss_gestion` → base de datos propia `inted`

**Contexto:** este proyecto (`C:\xampp\htdocs\inted`) es una copia de `C:\xampp\htdocs\structure`.
A partir de ahora deja de usar la base de datos compartida `ss_gestion` y trabaja contra su
propia base `inted` en el mismo PostgreSQL (localhost:5432, usuario `postgres`).

**Base de datos:**
- `inted` ya existía en PostgreSQL con 55 tablas (copia poblada). No hubo que crearla.
- Estaba 8 migraciones por detrás del código; se aplicaron todas (`maquinaria.0011`–`0015`,
  `almacen.0016`–`0017`, `registro.0004`). `migrate --check` → OK, sin pendientes.

**Cambios de configuración (apuntar a `inted`):**
- `.env` → `DB_NAME=inted` (antes `ss_gestion`).
- `config/settings.py` → default de `DB_NAME` cambiado a `'inted'`.
- `.env.example` → `DB_NAME=inted`.
- `iniciar.bat` → chequeo de conexión y mensaje ahora usan `inted`.

**Fix de migración necesario para aplicar sobre datos existentes:**
- `apps/maquinaria/migrations/0011_trabajador_perfil_completo.py` → se marcó `atomic = False`.
  Motivo: la migración borra `Trabajador`/`DocumentoTrabajador` (`wipe_trabajadores`) y luego hace
  `ALTER TABLE`; en PostgreSQL eso falla con *"pending trigger events"* cuando hay filas con FKs.
  Al no ser atómica, el `DELETE` se confirma antes de los `ALTER TABLE`. El esquema resultante es
  idéntico. (En `ss_gestion` no falló porque la tabla estaba vacía al aplicarla.)
  Nota: `wipe_trabajadores` borró los 2 trabajadores de prueba que traía la copia (0 documentos,
  0 salidas los referenciaban), que es justo lo que la migración pretende ("empezar limpio").

**Pendiente / no tocado:**
- Referencias a `ss_gestion` en documentación (`DOCUMENTACION_SISTEMA.md/.txt`) no se actualizaron
  por no ser puntos de conexión reales.
