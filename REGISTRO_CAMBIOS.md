# Registro de cambios — proyecto `inted`

Bitácora de cambios a partir de la separación de este proyecto respecto de `structure` / `ss_gestion`.
Entrada más reciente arriba. Formato de fecha: `AAAA-MM-DD`.

---

## 2026-12-03 — Sincronización completa con `structure` y documentación del repo

**Qué cambió en el código** (commits `8ae79be` … `146bb03` en `main`): inted quedó igual a
`structure` en código, migraciones, API REST (`apps/api`), app móvil (`mobile/`) y docs de dominio,
salvo lo propio de inted listado abajo. Se trajo por partes: requerimientos y maquinaria del
Jefe de obra, cuadrillas, logística (requerimientos, compras y proveedores, guías, cotizaciones y
almacén, reportes), restablecer proyecto, configuración y navegación, presupuesto restante, y la API.

**Migraciones nuevas que se aplicarán en `inted`** (todas vienen de `structure`):
- `presupuesto` 0013–0018, `requerimientos` 0016–0018, `maquinaria` 0016–0017, `proyectos` 0007.
- `logistica` 0006–0012 (proveedores, OC, guías con OC, soft delete de OC).
- `configuracion` 0024–0031:
  - **0024**: renombra el rol "Administrador de Obra" a "Jefe de obra" (idempotente).
  - **0025**: renombra "Almacen" a "Almacenero".
  - **0026**: **elimina la tabla `ConfigSunat`** (módulo SUNAT retirado). Irreversible: respaldar antes.
  - **0027–0031**: favicon, fondo y texto del login, y campos de perfil de usuario.
- `api` 0001–0002 (SyncLog, registro de maquinaria).

**Dependencias nuevas:** `djangorestframework>=3.15,<4.0` (no está en `requirements.txt` de
inted, que está marcado `skip-worktree` localmente). Instalarla en el entorno de cada máquina y en el VPS.

**Propio de inted (no se sincroniza desde `structure`):**
- `.env`, `.env.example`, `iniciar.bat`: apuntan a la base `inted` y al dominio.
- `config/settings.py`: `DB_NAME` por defecto `inted`; `ALLOWED_HOSTS` con `inted360.com`.
- `apps/maquinaria/migrations/0011_trabajador_perfil_completo.py`: `atomic = False` (ver 2026-11-02).
- `templates/logistica/_logistica_nav.html`: eliminado (no se usaba; referenciaba `logistica:inventarios`,
  que no existe). Sigue en `structure`.
- Usuario editable en `configuracion/usuarios` (validación de duplicados): cambio propio de inted.

**Verificación antes de subir:** `manage.py check`; `makemigrations --check` sin cambios; URLs y
templates válidos; pyflakes sin nombres indefinidos; barrido de 256 rutas GET sin errores 500 y 9
endpoints de la API con token en 200, sobre una base desechable migrada desde cero. **No probado:**
los POST de cotizaciones, guías y OC, y la compilación de la app Flutter.

**Procedimiento de despliegue en el VPS** (la base `inted`, no `ss_gestion`):
```bash
sudo -u postgres pg_dump -p 5433 -Fc inted > /root/inted_pre_sync_$(date +%F).dump   # respaldo
grep -E "DB_NAME|DB_PORT" /var/www/inted360/.env          # debe decir inted y 5433
cd /var/www/inted360
git pull origin main
pip3 install "djangorestframework>=3.15,<4.0"             # Python global 3.10, compartido con ss_gestion
DB_NAME=inted python3 manage.py migrate
python3 manage.py collectstatic --noinput
sudo systemctl restart inted
```
Comprobar después: `systemctl status inted`, login, y un GET a `/api/perfil/` con token.

**Documentación del repo:** `README.md` reescrito para inted (antes decía "structure"); se agregan
los índices de documentos y el procedimiento de despliegue.

---

## 2026-11-02 — Despliegue en producción: `inted360.com` EN LÍNEA ✅

Sitio productivo funcionando: `https://inted360.com` y `https://www.inted360.com` → HTTP 200
(login, admin y estáticos OK). Totalmente aislado de ssgestion.

**Infraestructura en el VPS `161.132.4.82` (reglas que hay que respetar):**

| | ssgestion (en uso, NO tocar) | inted (nuevo) |
|---|---|---|
| Carpeta | `/var/www/ssgestion` | `/var/www/inted360` |
| Servicio systemd | `ssgestion` (puerto 8000) | `inted` (puerto **8001**) |
| Block nginx | `sys360.cloud` | `inted360.com` / `www` |
| Repo | `harri28/structure` | `harri28/inted360` |
| **Base de datos** | `structure` | `inted` |
| Usuario DB | `appuser` | `appuser` (mismo rol) |
| **Cluster PostgreSQL** | **PG 14 · puerto 5433** | **PG 14 · puerto 5433** |

**Puntos críticos descubiertos durante el despliegue:**
- El VPS tiene **dos clusters Postgres**: PG 12 (5432) y **PG 14 (5433)**. El bueno es el **5433**:
  Django 5.2 exige PostgreSQL ≥ 14. El `.env` de inted **debe** tener `DB_PORT=5433`.
- `python3` es **global (Python 3.10)**, sin virtualenv. **Django 6.0.6 NO instala** ahí
  (6.0 exige Python ≥ 3.12). La app corre con el **Django 5.2.x global** ya instalado, igual que
  ssgestion. `pip3 install -r requirements.txt` falla en la línea de Django pero no bloquea
  (el 5.2.x ya está). No forzar Django 6 en este VPS.
- El servicio `inted.service` usa `Environment=PYTHONPATH=/var/www/inted360` y
  `WorkingDirectory=/var/www/inted360`; `ExecStart` con `uvicorn config.asgi:application`.
- Credenciales de DB de inted = las mismas de ssgestion (rol `appuser`), pero **base separada** `inted`.

**Deploy futuro (en el VPS):**
```bash
cd /var/www/inted360
git pull origin main
python3 manage.py migrate
python3 manage.py collectstatic --noinput
sudo systemctl restart inted
```

**Pendientes menores:**
- Quedó una base `inted` **vacía** en el cluster PG 12 (5432), sobrante inofensivo. Se puede borrar.
- `REGISTRO_CAMBIOS.md` y este despliegue aún no se pushean al repo (documentación local).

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
