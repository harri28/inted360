import 'dart:async';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/app_drawer.dart';

/// Órdenes de Compra del módulo Compras de Logística (modelo OrdenCompraLog
/// — flujo nuevo, independiente del legacy OrdenCompra de almacén).
class ComprasScreen extends StatefulWidget {
  final Proyecto proyecto;
  const ComprasScreen({super.key, required this.proyecto});

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  late Future<List<CompraLog>> _future;
  final _buscar = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _future = ApiService.listarCompras(widget.proyecto.id);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _recargar() async {
    setState(() {
      _future = ApiService.listarCompras(widget.proyecto.id, query: _query);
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
        title: const Text('Compras'),
        actions: [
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
              hintText: 'Buscar por N° OC, proveedor, RUC o factura',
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
          child: FutureBuilder<List<CompraLog>>(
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
              final ocs = snap.data ?? const <CompraLog>[];
              if (ocs.isEmpty) return _vacio();
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                itemCount: ocs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (_, i) => _tarjeta(ocs[i]),
              );
            },
          ),
        )),
      ]),
    );
  }

  Widget _tarjeta(CompraLog o) {
    final accent = colorPrimarioNotifier.value;
    return Material(
      color: PolarisColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => CompraDetailScreen(
            proyecto: widget.proyecto, compraId: o.id,
          ),
        )),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: PolarisColors.divider),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(BootstrapIcons.cart_check,
                      size: 14, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(o.numero,
                    style: const TextStyle(fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: PolarisColors.text))),
                Text(_soles(o.total),
                    style: TextStyle(fontSize: 13, color: accent,
                        fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              Text(o.proveedorNombre.isEmpty ? '—' : o.proveedorNombre,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5,
                      color: PolarisColors.text,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(BootstrapIcons.calendar3,
                    size: 11, color: PolarisColors.subdued),
                const SizedBox(width: 4),
                Text('Entrega ${o.fechaEntrega}',
                    style: const TextStyle(fontSize: 11,
                        color: PolarisColors.subdued)),
                const SizedBox(width: 12),
                Icon(_iconoPago(o.tipoPago), size: 11,
                    color: PolarisColors.subdued),
                const SizedBox(width: 4),
                Text(_labelPago(o.tipoPago),
                    style: const TextStyle(fontSize: 11,
                        color: PolarisColors.subdued)),
                const Spacer(),
                Text('${o.itemsN} ítems',
                    style: const TextStyle(fontSize: 11,
                        color: PolarisColors.subdued)),
              ]),
            ],
          ),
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
        child: const Icon(BootstrapIcons.cart_check,
            size: 28, color: PolarisColors.subdued),
      ),
      const SizedBox(height: 14),
      Text(
        _query.isEmpty
            ? 'No hay órdenes de compra.'
            : 'Sin resultados para "$_query".',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: PolarisColors.subdued),
      ),
    ]),
  )]);

  String _soles(String v) {
    final n = double.tryParse(v) ?? 0;
    return NumberFormat.currency(
        locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2).format(n);
  }

  IconData _iconoPago(String t) => switch (t) {
    'EFECTIVO'      => BootstrapIcons.cash,
    'TRANSFERENCIA' => BootstrapIcons.bank,
    'CREDITO'       => BootstrapIcons.credit_card,
    _               => BootstrapIcons.wallet2,
  };

  String _labelPago(String t) => switch (t) {
    'EFECTIVO'      => 'Efectivo',
    'TRANSFERENCIA' => 'Transferencia',
    'CREDITO'       => 'Crédito',
    _               => t,
  };
}

// ─── Detalle ─────────────────────────────────────────────────────────────

class CompraDetailScreen extends StatelessWidget {
  final Proyecto proyecto;
  final int      compraId;
  const CompraDetailScreen({
    super.key, required this.proyecto, required this.compraId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(proyecto: proyecto),
      appBar: AppBar(title: const Text('Detalle de OC')),
      body: FutureBuilder<CompraLog>(
        future: ApiService.detalleCompra(compraId),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(padding: const EdgeInsets.all(24),
                child: Text('Error: ${snap.error}',
                    style: const TextStyle(color: PolarisColors.critical)));
          }
          final o = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              _hero(o),
              const SizedBox(height: 14),
              _seccionProveedor(o),
              const SizedBox(height: 14),
              _seccionPago(o),
              const SizedBox(height: 14),
              _seccionItems(o),
              if (o.observaciones.isNotEmpty) ...[
                const SizedBox(height: 14),
                _seccionObs(o),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _hero(CompraLog o) {
    final accent = colorPrimarioNotifier.value;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PolarisColors.surface,
        border: Border.all(color: PolarisColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Container(width: 56, height: 56,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(BootstrapIcons.cart_check, size: 26, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(o.numero,
                style: const TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: PolarisColors.text)),
            const SizedBox(height: 2),
            Text('Entrega ${o.fechaEntrega}  ·  ${o.itemsN} ítems',
                style: const TextStyle(fontSize: 11.5,
                    color: PolarisColors.subdued)),
          ],
        )),
        Text(_soles(o.total),
            style: TextStyle(fontSize: 16, color: accent,
                fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _seccionProveedor(CompraLog o) => _card(
    titulo: 'Proveedor', icono: BootstrapIcons.building,
    hijos: [
      _row('RAZÓN SOCIAL',
           o.proveedorNombre.isEmpty ? '—' : o.proveedorNombre),
      _row('RUC',
           o.proveedorRuc.isEmpty ? '—' : o.proveedorRuc),
    ],
  );

  Widget _seccionPago(CompraLog o) {
    return _card(
      titulo: 'Pago y factura', icono: BootstrapIcons.receipt,
      hijos: [
        _row('TIPO PAGO', _labelPago(o.tipoPago)),
        _row('N° FACTURA',
             o.numeroFactura.isEmpty ? '—' : o.numeroFactura),
        _row('COSTO ENVÍO', _soles(o.costoEnvio)),
        _row('SUBTOTAL',    _soles(o.subtotalItems)),
      ],
    );
  }

  Widget _seccionItems(CompraLog o) {
    final accent = colorPrimarioNotifier.value;
    return _card(
      titulo: 'Ítems · ${o.detalles.length}', icono: BootstrapIcons.boxes,
      hijos: [
        if (o.detalles.isEmpty)
          const Text('Sin ítems.',
              style: TextStyle(fontSize: 12, color: PolarisColors.subdued))
        else
          Column(children: [
            for (final d in o.detalles) ...[
              Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.descripcion,
                            maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: PolarisColors.text)),
                        const SizedBox(height: 2),
                        Text('${d.cantidad} ${d.unidad} × ${_soles(d.precioUnitario)}',
                            style: const TextStyle(fontSize: 11,
                                color: PolarisColors.subdued)),
                      ],
                    )),
                    const SizedBox(width: 10),
                    Text(_soles(d.subtotal),
                        style: const TextStyle(fontSize: 12.5,
                            color: PolarisColors.text,
                            fontWeight: FontWeight.w700)),
                  ]),
              ),
              if (d != o.detalles.last) const Divider(height: 1),
            ],
          ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Text('TOTAL',
                style: TextStyle(fontSize: 12, color: accent,
                    fontWeight: FontWeight.w700, letterSpacing: 0.3)),
            const Spacer(),
            Text(_soles(o.total),
                style: TextStyle(fontSize: 14, color: accent,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
      ],
    );
  }

  Widget _seccionObs(CompraLog o) => _card(
    titulo: 'Observaciones', icono: BootstrapIcons.card_text,
    hijos: [
      Text(o.observaciones,
          style: const TextStyle(fontSize: 12.5,
              color: PolarisColors.text, height: 1.4)),
    ],
  );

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
      SizedBox(width: 110,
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

  String _soles(String v) {
    final n = double.tryParse(v) ?? 0;
    return NumberFormat.currency(
        locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2).format(n);
  }

  String _labelPago(String t) => switch (t) {
    'EFECTIVO'      => 'Efectivo',
    'TRANSFERENCIA' => 'Transferencia',
    'CREDITO'       => 'Crédito',
    _               => t,
  };
}
