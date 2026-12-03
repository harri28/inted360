import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../services/storage.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_drawer.dart';

/// Salidas de almacén — consumo hacia la obra.
/// El Jefe de Obra con `puede_gestionar_salidas` puede registrar salidas.
class SalidasScreen extends StatefulWidget {
  final Proyecto proyecto;
  const SalidasScreen({super.key, required this.proyecto});

  @override
  State<SalidasScreen> createState() => _SalidasScreenState();
}

class _SalidasScreenState extends State<SalidasScreen> {
  late Future<List<Salida>> _future;
  bool _puedeCrear = false;

  @override
  void initState() {
    super.initState();
    _future = ApiService.listarSalidas(widget.proyecto.id);
    Storage.puede('puede_gestionar_salidas').then((v) {
      if (mounted) setState(() => _puedeCrear = v);
    });
  }

  Future<void> _recargar() async {
    setState(() {
      _future = ApiService.listarSalidas(widget.proyecto.id);
    });
    await _future;
  }

  Future<void> _nuevaSalida() async {
    final creada = await Navigator.push<bool>(
      context, MaterialPageRoute(
        builder: (_) => _SalidaFormScreen(proyecto: widget.proyecto),
      ),
    );
    if (creada == true) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(proyecto: widget.proyecto),
      bottomNavigationBar: AppBottomNav(
        proyecto: widget.proyecto, activo: TabActivo.salidas),
      appBar: AppBar(
        title: const Text('Salidas', style: TextStyle(fontSize: 16)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _recargar),
        ],
      ),
      floatingActionButton: _puedeCrear
          ? FloatingActionButton.extended(
              onPressed: _nuevaSalida,
              icon: const Icon(Icons.add),
              label: const Text('Nueva salida'),
            )
          : null,
      body: FutureBuilder<List<Salida>>(
        future: _future,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(padding: const EdgeInsets.all(24),
                child: Text('Error: ${snap.error}'));
          }
          final list = snap.data ?? const <Salida>[];
          if (list.isEmpty) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No hay salidas registradas.',
                  style: TextStyle(color: Colors.grey)),
            ));
          }
          return RefreshIndicator(
            onRefresh: _recargar,
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final s = list[i];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.outbox, color: Colors.deepOrange),
                  title: Text(s.numeroCompleto,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${s.fecha} · ${s.destino.isEmpty ? '—' : s.destino}'),
                  trailing: Text('S/ ${s.total}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => _SalidaDetalleScreen(
                      proyecto: widget.proyecto, salidaId: s.id,
                    ),
                  )),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SalidaDetalleScreen extends StatelessWidget {
  final Proyecto proyecto;
  final int salidaId;
  const _SalidaDetalleScreen({required this.proyecto, required this.salidaId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(proyecto: proyecto),
      appBar: AppBar(title: const Text('Detalle salida', style: TextStyle(fontSize: 16))),
      body: FutureBuilder<Salida>(
        future: ApiService.detalleSalida(salidaId),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(padding: const EdgeInsets.all(24),
                child: Text('Error: ${snap.error}'));
          }
          final s = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Text(s.numeroCompleto,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              Text(s.fecha),
              const SizedBox(height: 10),
              if (s.destino.isNotEmpty)      _info('Destino', s.destino),
              if (s.responsable.isNotEmpty)  _info('Responsable', s.responsable),
              if (s.observaciones.isNotEmpty)_info('Observaciones', s.observaciones),
              const Divider(height: 24),
              const Text('Detalle', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...s.detalles.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  title: Text(d.descripcion,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${d.cantidad} ${d.unidad}'),
                  trailing: Text(d.subtotal,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              )),
              const Divider(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: Text('Total: S/ ${s.total}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: RichText(text: TextSpan(
      style: const TextStyle(color: Colors.black87, fontSize: 13),
      children: [
        TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        TextSpan(text: value),
      ],
    )),
  );
}

/// Form de nueva salida. Línea por línea elegida contra el stock del proyecto.
class _SalidaFormScreen extends StatefulWidget {
  final Proyecto proyecto;
  const _SalidaFormScreen({required this.proyecto});

  @override
  State<_SalidaFormScreen> createState() => _SalidaFormScreenState();
}

class _SalidaFormScreenState extends State<_SalidaFormScreen> {
  DateTime _fecha = DateTime.now();
  final _destino      = TextEditingController();
  final _responsable  = TextEditingController();
  final _observaciones= TextEditingController();
  final List<_LineaForm> _lineas = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    Storage.getUserFull().then((n) {
      if (mounted && n != null) _responsable.text = n;
    });
  }

  Future<void> _elegirInsumo() async {
    final elegido = await showModalBottomSheet<Insumo>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BuscadorInsumoSheet(proyectoId: widget.proyecto.id),
    );
    if (elegido != null) {
      setState(() => _lineas.add(_LineaForm(insumo: elegido)));
    }
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context, initialDate: _fecha,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _guardar() async {
    if (_lineas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Agrega al menos un ítem.'),
      ));
      return;
    }
    setState(() => _guardando = true);
    try {
      await ApiService.crearSalida(
        proyectoId:    widget.proyecto.id,
        fecha:         DateFormat('yyyy-MM-dd').format(_fecha),
        destino:       _destino.text.trim(),
        responsable:   _responsable.text.trim(),
        observaciones: _observaciones.text.trim(),
        detalles: _lineas.map((l) => LineaDocumento(
          insumoId:       l.insumo.id,
          descripcion:    l.insumo.descripcion,
          unidad:         l.insumo.unidad,
          cantidad:       l.cantidad.text.trim(),
          precioUnitario: '0',
          subtotal:       '0',
          observaciones:  l.observaciones.text.trim(),
        )).toList(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Salida registrada.'), backgroundColor: Colors.green,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva salida', style: TextStyle(fontSize: 16))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(child: ListTile(
            dense: true,
            leading: const Icon(Icons.calendar_today, size: 18),
            title: const Text('Fecha'),
            subtitle: Text(DateFormat('dd/MM/yyyy').format(_fecha)),
            onTap: _elegirFecha,
          )),
          const SizedBox(height: 10),
          TextField(
            controller: _destino,
            decoration: const InputDecoration(
              labelText: 'Destino', border: OutlineInputBorder(), isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _responsable,
            decoration: const InputDecoration(
              labelText: 'Responsable', border: OutlineInputBorder(), isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _observaciones, maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Observaciones', border: OutlineInputBorder(), isDense: true,
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            const Expanded(child: Text('Ítems',
                style: TextStyle(fontWeight: FontWeight.bold))),
            OutlinedButton.icon(
              onPressed: _elegirInsumo,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Agregar'),
            ),
          ]),
          const SizedBox(height: 8),
          if (_lineas.isEmpty)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Sin ítems. Pulsa "Agregar".',
                  style: TextStyle(color: Colors.grey)),
            ),
          ..._lineas.asMap().entries.map((e) => Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(e.value.insumo.descripcion,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _lineas.removeAt(e.key)),
                    ),
                  ]),
                  Row(children: [
                    SizedBox(width: 120, child: TextField(
                      controller: e.value.cantidad,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Cantidad',
                        helperText: e.value.insumo.unidad,
                        isDense: true, border: const OutlineInputBorder(),
                      ),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(
                      controller: e.value.observaciones,
                      decoration: const InputDecoration(
                        labelText: 'Observación', isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    )),
                  ]),
                ],
              ),
            ),
          )),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: _guardando
                  ? const SizedBox(height: 18, width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Guardar salida', style: TextStyle(fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineaForm {
  final Insumo insumo;
  final TextEditingController cantidad = TextEditingController();
  final TextEditingController observaciones = TextEditingController();
  _LineaForm({required this.insumo});
}

/// Buscador modal de insumos del proyecto — devuelve el Insumo elegido.
class _BuscadorInsumoSheet extends StatefulWidget {
  final int proyectoId;
  const _BuscadorInsumoSheet({required this.proyectoId});

  @override
  State<_BuscadorInsumoSheet> createState() => _BuscadorInsumoSheetState();
}

class _BuscadorInsumoSheetState extends State<_BuscadorInsumoSheet> {
  final _c = TextEditingController();
  List<Insumo> _res = const [];
  bool _buscando = false;

  Future<void> _buscar() async {
    setState(() => _buscando = true);
    try {
      _res = await ApiService.buscarInsumos(widget.proyectoId, _c.text.trim());
    } catch (_) {
      _res = const [];
    }
    if (mounted) setState(() => _buscando = false);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              TextField(
                controller: _c, autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _buscar(),
                decoration: InputDecoration(
                  hintText: 'Buscar insumo del presupuesto',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true, border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _buscar,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _buscando
                    ? const Center(child: CircularProgressIndicator())
                    : _res.isEmpty
                        ? const Center(child: Text('Busca un insumo por código o descripción.',
                            style: TextStyle(color: Colors.grey)))
                        : ListView.separated(
                            itemCount: _res.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final x = _res[i];
                              return ListTile(
                                dense: true,
                                title: Text(x.descripcion,
                                    maxLines: 2, overflow: TextOverflow.ellipsis),
                                subtitle: Text('${x.codigo} · ${x.unidad} · '
                                    'saldo ${x.saldoDisponible}'),
                                onTap: () => Navigator.pop(context, x),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
