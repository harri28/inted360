# inted

Sistema de gestión de obras para el Jefe de obra, Almacenero y Logística:
presupuesto (S10 / Excel), requerimientos de obra, cotizaciones, órdenes de
compra, guías de remisión, almacén, maquinaria y cuadrillas, reportes, y una
API REST con su app móvil Flutter.

Este proyecto nace de `structure` (`ss_gestion`) y tiene su propia base de
datos y dominio. Ver [REGISTRO_CAMBIOS.md](REGISTRO_CAMBIOS.md).

## Stack

- Django 6.0.6 · Python 3.12 (local) · PostgreSQL 14
- Frontend: Bootstrap 5.3 + Bootstrap Icons, sin paso de build
- Servidor: Uvicorn (ASGI) en `servidor_asgi.py`. `servidor.py` (Waitress) es legado.
- API REST: Django REST Framework (token + sesión) para la app móvil
- App móvil: `mobile/` (Flutter), ver [APP_MOVIL.md](APP_MOVIL.md)

## Puesta en marcha (desarrollo)

```bash
pip install -r requirements.txt
pip install "djangorestframework>=3.15,<4.0"   # requerido por apps/api
cp .env.example .env                           # completar SECRET_KEY y DB_*
python manage.py migrate
python manage.py createsuperuser
python servidor_asgi.py                        # o: python manage.py runserver
```

Variables de `.env`: `SECRET_KEY` (obligatoria), `DEBUG`, `ALLOWED_HOSTS`,
`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`.

Tras cambiar CSS o JS: `python manage.py collectstatic --noinput`.

## Estructura

| Carpeta | Responsabilidad |
|---|---|
| `apps/proyectos` | Proyectos, equipo por proyecto, dashboards, restablecer |
| `apps/presupuesto` | Partidas, insumos, ACU, ampliaciones, avance físico, importación S10/Excel |
| `apps/requerimientos` | Requerimientos de obra (BORRADOR → ENVIADO → … → ATENDIDO) |
| `apps/almacen` | Entradas, salidas, cotizaciones, órdenes de compra, guías de almacén |
| `apps/logistica` | Revisión de requerimientos, compras, proveedores, guías de remisión |
| `apps/maquinaria` | Maquinaria, turnos (parte diario), personal, cuadrillas, asistencia |
| `apps/reportes` | Reportes de obra con exportación a Excel |
| `apps/configuracion` | Empresa, apariencia, roles y permisos, usuarios, catálogos |
| `apps/registro` | Bitácora de actividad y notificaciones |
| `apps/catalogo` | Catálogo de productos compartido |
| `apps/api` | API REST para la app móvil |
| `config/` | Settings, URLs, permisos (`permisos.py`), middleware, context processors |
| `mobile/` | App Flutter del Jefe de obra |

## Documentación

| Documento | Qué contiene |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Guía de trabajo para el asistente (comandos, convenciones) |
| [REGLAS_NEGOCIO.md](REGLAS_NEGOCIO.md) | Reglas de negocio: contadores de insumos, flujos, guías, presupuesto. Leer antes de tocar lógica de requerimientos, logística o presupuesto |
| [REQUISITOS_FUNCIONALES.md](REQUISITOS_FUNCIONALES.md) | Especificación funcional por módulo |
| [DOCUMENTACION_SISTEMA.md](DOCUMENTACION_SISTEMA.md) | Documentación funcional extensa |
| [ARQUITECTURA_RBAC.md](ARQUITECTURA_RBAC.md) | Roles, permisos y acceso por proyecto |
| [arquitectura_structure.md](arquitectura_structure.md) | Decisiones de arquitectura |
| [DECISIONES.md](DECISIONES.md) | Registro de decisiones y retiros de funcionalidad |
| [APP_MOVIL.md](APP_MOVIL.md) | Plan y estado de la app móvil |
| [config_vps.md](config_vps.md) | Notas de despliegue en el VPS |
| [REGISTRO_CAMBIOS.md](REGISTRO_CAMBIOS.md) | Bitácora de cambios de infraestructura y de sincronización |
| [version2.md](version2.md) | Mejoras del sistema para portar a `ss_gestion` (repo `structure`) |

## Despliegue

Procedimiento completo en [REGISTRO_CAMBIOS.md](REGISTRO_CAMBIOS.md) y
[config_vps.md](config_vps.md). Resumen:

```bash
cd /var/www/inted360
git pull origin main
DB_NAME=inted python3 manage.py migrate     # antes, respaldo de la base inted
python3 manage.py collectstatic --noinput
sudo systemctl restart inted
```

El VPS corre Python 3.10 con Django 5.2 global, compartido con `ss_gestion`.
No forzar Django 6 ni hacer `pip install -U` global sin revisar ese proyecto.

## Pruebas

No hay suite de pruebas automatizadas (los `tests.py` están vacíos). La
verificación actual es `python manage.py check`,
`python manage.py makemigrations --check --dry-run` y prueba manual en la
interfaz.
