import 'dart:async';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/app_drawer.dart';

/// Catálogo global de proveedores. Solo lectura.
class ProveedoresScreen extends StatefulWidget {
  final Proyecto proyecto;
  const ProveedoresScreen({super.key, required this.proyecto});

  @override
  State<ProveedoresScreen> createState() => _ProveedoresScreenState();
}

class _ProveedoresScreenState extends State<ProveedoresScreen> {
  late Future<List<Proveedor>> _future;
  final _buscar = TextEditingController();
  String _query  = '';
  String _estado = ''; // '' | activos | inactivos
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _future = ApiService.listarProveedores();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _recargar() async {
    setState(() {
      _future = ApiService.listarProveedores(query: _query, estado: _estado);
    });
    await _future;
  }

  void _onQuery(String v) {
    _query = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _recargar);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(proyecto: widget.proyecto),
      appBar: AppBar(
        title: const Text('Proveedores'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(BootstrapIcons.filter, size: 16),
            onSelected: (v) { setState(() => _estado = v); _recargar(); },
            itemBuilder: (_) => const [
              PopupMenuItem(value: '',          child: Text('Todos')),
              PopupMenuItem(value: 'activos',   child: Text('Activos')),
              PopupMenuItem(value: 'inactivos', child: Text('Inactivos')),
            ],
          ),
          IconButton(icon: const Icon(BootstrapIcons.arrow_clockwise, size: 16),
              onPressed: _recargar),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _buscar,
            onChanged: _onQuery,
            decoration: InputDecoration(
              hintText: 'Buscar por razón social, RUC o nombre comercial',
              prefixIcon: const Icon(BootstrapIcons.search, size: 14),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 40, minHeight: 20),
              isDense: true,
              suffixIcon: _query.isEmpty ? null : IconButton(
                icon: const Icon(BootstrapIcons.x, size: 14),
                onPressed: () {
                  _buscar.clear();
                  _query = '';
                  _recargar();
                },
              ),
            ),
          ),
        ),
        Expanded(child: RefreshIndicator(
          onRefresh: _recargar,
          child: FutureBuilder<List<Proveedor>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return ListView(children: [Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error: ${snap.error}',
                      style: const TextStyle(color: PolarisColors.critical)),
                )]);
              }
              final provs = snap.data ?? const <Proveedor>[];
              if (provs.isEmpty) return _vacio();
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                itemCount: provs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (_, i) => _tarjeta(provs[i]),
              );
            },
          ),
        )),
      ]),
    );
  }

  Widget _tarjeta(Proveedor p) {
    final accent = colorPrimarioNotifier.value;
    return Material(
      color: PolarisColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => ProveedorDetailScreen(
            proyecto: widget.proyecto, proveedorId: p.id,
          ),
        )),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: PolarisColors.divider),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            Container(width: 40, height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(BootstrapIcons.building, size: 18, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(p.razonSocial,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: PolarisColors.text))),
                  if (!p.activo)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: PolarisColors.subtle,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('Inactivo',
                          style: TextStyle(fontSize: 9,
                              color: PolarisColors.subdued,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3)),
                    ),
                ]),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(BootstrapIcons.credit_card_2_front,
                      size: 11, color: PolarisColors.subdued),
                  const SizedBox(width: 4),
                  Text(p.ruc.isEmpty ? '—' : p.ruc,
                      style: const TextStyle(fontSize: 11,
                          color: PolarisColors.subdued,
                          fontFamily: 'monospace')),
                  if (p.telefono.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    const Icon(BootstrapIcons.telephone,
                        size: 11, color: PolarisColors.subdued),
                    const SizedBox(width: 4),
                    Text(p.telefono,
                        style: const TextStyle(fontSize: 11,
                            color: PolarisColors.subdued)),
                  ],
                ]),
              ],
            )),
            const SizedBox(width: 6),
            const Icon(BootstrapIcons.chevron_right,
                size: 12, color: PolarisColors.subdued),
          ]),
        ),
      ),
    );
  }

  Widget _vacio() => ListView(children: [Padding(
    padding: const EdgeInsets.all(40),
    child: Column(children: [
      Container(width: 72, height: 72,
        decoration: BoxDecoration(
          color: PolarisColors.subtle, shape: BoxShape.circle,
          border: Border.all(color: PolarisColors.divider),
        ),
        child: const Icon(BootstrapIcons.building,
            size: 28, color: PolarisColors.subdued),
      ),
      const SizedBox(height: 14),
      Text(
        _query.isEmpty
            ? 'No hay proveedores registrados.'
            : 'Sin resultados para "$_query".',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: PolarisColors.subdued),
      ),
    ]),
  )]);
}

// ─── Detalle de proveedor ────────────────────────────────────────────────

class ProveedorDetailScreen extends StatelessWidget {
  final Proyecto proyecto;
  final int      proveedorId;
  const ProveedorDetailScreen({
    super.key, required this.proyecto, required this.proveedorId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(proyecto: proyecto),
      appBar: AppBar(title: const Text('Proveedor')),
      body: FutureBuilder<Proveedor>(
        future: ApiService.detalleProveedor(proveedorId),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(padding: const EdgeInsets.all(24),
                child: Text('Error: ${snap.error}',
                    style: const TextStyle(color: PolarisColors.critical)));
          }
          final p = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              _hero(p),
              const SizedBox(height: 14),
              _seccionGeneral(p),
              const SizedBox(height: 14),
              _seccionContacto(p),
              const SizedBox(height: 14),
              _seccionSunat(p),
            ],
          );
        },
      ),
    );
  }

  Widget _hero(Proveedor p) {
    final accent = colorPrimarioNotifier.value;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PolarisColors.surface,
        border: Border.all(color: PolarisColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        Container(width: 64, height: 64,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(BootstrapIcons.building, size: 30, color: accent),
        ),
        const SizedBox(height: 12),
        Text(p.razonSocial,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15,
                fontWeight: FontWeight.w700,
                color: PolarisColors.text)),
        if (p.nombreComercial.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(p.nombreComercial,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5,
                  color: PolarisColors.subdued,
                  fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: (p.activo ? PolarisColors.success : PolarisColors.subdued)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(p.activo ? 'Activo' : 'Inactivo',
              style: TextStyle(fontSize: 10, letterSpacing: 0.3,
                  fontWeight: FontWeight.w700,
                  color: p.activo
                      ? PolarisColors.success : PolarisColors.subdued)),
        ),
      ]),
    );
  }

  Widget _seccionGeneral(Proveedor p) => _card(
    titulo: 'Identificación', icono: BootstrapIcons.credit_card_2_front,
    hijos: [
      _row('RUC / DNI', p.ruc.isEmpty ? '—' : p.ruc),
      _row('RAZÓN SOCIAL', p.razonSocial),
      if (p.nombreComercial.isNotEmpty)
        _row('NOMBRE COMERCIAL', p.nombreComercial),
    ],
  );

  Widget _seccionContacto(Proveedor p) => _card(
    titulo: 'Contacto', icono: BootstrapIcons.envelope,
    hijos: [
      _row('TELÉFONO',    p.telefono.isEmpty    ? '—' : p.telefono),
      _row('E-MAIL',      p.email.isEmpty       ? '—' : p.email),
      _row('CONTACTO',    p.personaContacto.isEmpty ? '—' : p.personaContacto),
      _row('DIRECCIÓN',   p.direccion.isEmpty   ? '—' : p.direccion),
      if (p.referencia.isNotEmpty)
        _row('REFERENCIA',p.referencia),
    ],
  );

  Widget _seccionSunat(Proveedor p) {
    final tieneAlgo = p.estadoSunat.isNotEmpty || p.condicionSunat.isNotEmpty ||
                      p.tipoContribuyente.isNotEmpty ||
                      p.fechaInicioActividades.isNotEmpty;
    if (!tieneAlgo) return const SizedBox.shrink();
    return _card(
      titulo: 'SUNAT', icono: BootstrapIcons.shield_check,
      hijos: [
        if (p.estadoSunat.isNotEmpty)
          _row('ESTADO', p.estadoSunat),
        if (p.condicionSunat.isNotEmpty)
          _row('CONDICIÓN', p.condicionSunat),
        if (p.tipoContribuyente.isNotEmpty)
          _row('TIPO', p.tipoContribuyente),
        if (p.fechaInicioActividades.isNotEmpty)
          _row('INICIO ACT.', p.fechaInicioActividades),
      ],
    );
  }

  Widget _card({
    required String titulo, required IconData icono,
    required List<Widget> hijos,
  }) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
    decoration: BoxDecoration(
      color: PolarisColors.surface,
      border: Border.all(color: PolarisColors.divider),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(icono, size: 14, color: PolarisColors.subdued),
        const SizedBox(width: 8),
        Text(titulo,
            style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w700, color: PolarisColors.text)),
      ]),
      const SizedBox(height: 10),
      ...hijos,
    ]),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 125,
        child: Text(label,
            style: const TextStyle(fontSize: 10, letterSpacing: 0.3,
                color: PolarisColors.subdued,
                fontWeight: FontWeight.w600)),
      ),
      Expanded(child: Text(value,
          style: const TextStyle(fontSize: 12.5,
              color: PolarisColors.text,
              fontWeight: FontWeight.w500))),
    ]),
  );
}
