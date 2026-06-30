
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFF36A1C),
      primary: const Color(0xFFF36A1C),
      secondary: const Color(0xFF0B1E33),
      surface: const Color(0xFFF7F9FE),
      background: const Color(0xFFF2F5FB),
    );

    return MaterialApp(
      title: 'Bodega',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        textTheme: GoogleFonts.montserratTextTheme(),
        scaffoldBackgroundColor: const Color(0xFFF2F5FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0B1E33),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E7EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E7EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFF36A1C), width: 1.6),
          ),
        ),
      ),
      home: const AppRoot(),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  final SupabaseClient _supabase = Supabase.instance.client;
  StreamSubscription<AuthState>? _authSub;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _session = _supabase.auth.currentSession;
    _authSub = _supabase.auth.onAuthStateChange.listen((data) {
      setState(() => _session = data.session);
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _session == null
        ? LoginScreen(
            onSuccess: () => setState(() {
              _session = _supabase.auth.currentSession;
            }),
          )
        : Dashboard(
            email: _session?.user.email ?? 'Usuario',
            onLogout: () => _supabase.auth.signOut(),
          );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSuccess});

  final VoidCallback onSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = false;
  String _email = '';
  String _password = '';
  String _msg = '';

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _msg = '';
    });
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: _email.trim(),
        password: _password,
      );
      if (response.user == null) {
        setState(() {
          _loading = false;
          _msg = 'Error al iniciar sesion.';
        });
        return;
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _msg = 'Error al iniciar sesion.';
      });
      return;
    }
    setState(() {
      _loading = false;
    });
    widget.onSuccess();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F0B1E33),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/logo-bkn1.png',
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Iniciar sesion',
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0B1E33),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Acceso al panel de inventario.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 16),
                  if (_msg.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF2C6C6)),
                      ),
                      child: Text(
                        _msg,
                        style: const TextStyle(
                          color: Color(0xFFA61B1B),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const Text('Email', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    onChanged: (value) => setState(() => _email = value),
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'correo@empresa.com'),
                  ),
                  const SizedBox(height: 12),
                  const Text('Contrasena', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    onChanged: (value) => setState(() => _password = value),
                    obscureText: true,
                    decoration: const InputDecoration(hintText: '********'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF36A1C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(_loading ? 'Ingresando...' : 'Ingresar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key, required this.email, required this.onLogout});

  final String email;
  final VoidCallback onLogout;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  int _tabIndex = 0;
  bool _loading = false;
  String _msg = '';
  bool _msgOk = true;

  // catalogo
  List<Categoria> _categorias = [];
  int? _categoriaId;

  // producto form
  String _sku = '';
  String _nombre = '';
  String _marca = '';
  String _modelo = '';
  String _anio = '';
  String _descripcion = '';
  XFile? _imageFile;
  Uint8List? _imageBytes;

  // busqueda
  String _q = '';
  List<Producto> _resultados = [];
  Producto? _seleccionado;
  List<StockBodega> _stockBodegas = [];
  String? _fotoSignedUrl;
  String? _contenedorId;
  String _cantidadEntrada = '';
  List<Bodega> _bodegas = [];
  int? _bodegaId;

  // ventas
  String _clienteNombre = '';
  String _clienteTelefono = '';
  String _cantidadVenta = '';
  String _precioVenta = '';
  List<VentaReciente> _ventasRecientes = [];

  // transferencias
  int? _bodegaOrigenId;
  int? _bodegaDestinoId;
  String _cantidadTransfer = '';
  String _observacionTransfer = '';
  _ActorInfo? _actorInfo;

  @override
  void initState() {
    super.initState();
    _loadInit();
  }

  Future<void> _loadInit() async {
    try {
      setState(() => _loading = true);
      final categoriasData = await _supabase
          .from('categorias_generales')
          .select('id,nombre')
          .order('id');
      _categorias = (categoriasData as List)
          .map((c) => Categoria(id: c['id'] as int, nombre: c['nombre'] as String))
          .toList();
      if (_categorias.isNotEmpty) _categoriaId = _categorias.first.id;

      final bodegasData =
          await _supabase.from('bodegas').select('id,nombre').order('id');
      _bodegas = (bodegasData as List)
          .map((b) => Bodega(id: (b['id'] as num).toInt(), nombre: b['nombre']))
          .toList();
      if (_bodegas.isNotEmpty) {
        _bodegaId = _bodegas.first.id;
        _bodegaOrigenId = _bodegas.first.id;
        _bodegaDestinoId =
            _bodegas.length > 1 ? _bodegas[1].id : _bodegas.first.id;
      }
    } catch (e) {
      _setMsg('Error cargando datos iniciales.', ok: false);
    } finally {
      setState(() => _loading = false);
    }
  }

  void _setMsg(String value, {required bool ok}) {
    setState(() {
      _msg = value;
      _msgOk = ok;
    });
  }

  Future<_ActorInfo?> _loadActorInfo() async {
    if (_actorInfo != null) return _actorInfo;
    final user = _supabase.auth.currentSession?.user;
    if (user == null) return null;

    String? email = user.email;
    String rol = 'worker';

    try {
      final prof = await _supabase
          .from('profiles')
          .select('rol,email')
          .eq('user_id', user.id)
          .single();
      if (prof is Map) {
        email = (prof['email'] as String?) ?? email;
        final r = prof['rol'] as String?;
        if (r != null && r.isNotEmpty) rol = r;
      }
    } catch (_) {
      // no-op: si falla, usamos email/rol por defecto
    }

    _actorInfo = _ActorInfo(userId: user.id, email: email, rol: rol);
    return _actorInfo;
  }

  Future<void> _logMovimiento({
    required String tipo,
    String? productoId,
    String? productoNombre,
    int? bodegaOrigenId,
    int? bodegaDestinoId,
    int? cantidad,
    String? referenciaTipo,
    String? referenciaId,
    String? nota,
    Map<String, dynamic>? payload,
  }) async {
    try {
      final actor = await _loadActorInfo();
      if (actor == null) return;
      await _supabase.from('movimientos').insert([
        {
          'actor_user_id': actor.userId,
          'actor_email': actor.email,
          'actor_rol': actor.rol,
          'tipo': tipo,
          'producto_id': productoId,
          'producto_nombre': productoNombre,
          'bodega_origen_id': bodegaOrigenId,
          'bodega_destino_id': bodegaDestinoId,
          'cantidad': cantidad,
          'referencia_tipo': referenciaTipo,
          'referencia_id': referenciaId,
          'nota': nota,
          'payload': payload,
        }
      ]);
    } catch (_) {
      // no-op: el log no debe romper el flujo principal
    }
  }

  Future<void> _buscar() async {
    try {
      _setMsg('', ok: true);
      setState(() {
        _seleccionado = null;
        _stockBodegas = [];
        _fotoSignedUrl = null;
        _ventasRecientes = [];
      });

      final query = _q.trim();
      if (query.isEmpty) {
        setState(() => _resultados = []);
        return;
      }

      final data = await _supabase.rpc('buscar_productos', params: {'q': query});
      setState(() {
        _resultados =
            (data as List).map((p) => Producto.fromMap(p)).toList();
      });
    } catch (e) {
      _setMsg('Error en la busqueda.', ok: false);
    }
  }

  Future<void> _seleccionarProducto(Producto p) async {
    setState(() {
      _seleccionado = p;
      _fotoSignedUrl = null;
      _stockBodegas = [];
      _ventasRecientes = [];
    });

    final sb = await _supabase
        .from('v_stock_por_bodega')
        .select('bodega_id,bodega,stock')
        .eq('producto_id', p.id)
        .order('bodega_id');
    _stockBodegas = (sb as List)
        .map((s) => StockBodega(
              bodegaId: (s['bodega_id'] as num).toInt(),
              bodega: s['bodega'] as String,
              stock: (s['stock'] as num).toInt(),
            ))
        .toList();

    if (p.fotoUrl != null) {
      final res = await _supabase.storage
          .from('product-images')
          .createSignedUrl(p.fotoUrl!, 60 * 60);
      if (res != null) {
        _fotoSignedUrl = res;
      }
    }

    final vr = await _supabase
        .from('v_ventas_por_producto')
        .select('fecha,cliente,telefono,bodega,cantidad,precio')
        .eq('producto_id', p.id)
        .order('fecha', ascending: false)
        .limit(10);
    _ventasRecientes =
        (vr as List).map((v) => VentaReciente.fromMap(v)).toList();

    setState(() {});
  }

  String _randomId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    return List.generate(16, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<String> _subirImagen() async {
    if (_imageBytes == null || _imageFile == null) {
      throw Exception('Debes seleccionar una foto.');
    }
    final ext = _imageFile!.name.split('.').last;
    final safeName = '${_randomId()}.$ext';

    await _supabase.storage
        .from('product-images')
        .uploadBinary(safeName, _imageBytes!);

    return safeName;
  }

  Future<void> _crearProducto() async {
    try {
      setState(() => _loading = true);
      if (_categoriaId == null) throw Exception('Selecciona categoria.');
      if (_nombre.trim().isEmpty) throw Exception('Nombre es obligatorio.');
      if (_imageBytes == null) throw Exception('Foto obligatoria.');

      final path = await _subirImagen();
      final created = await _supabase
          .from('productos')
          .insert([
            {
              'categoria_id': _categoriaId,
              'sku': _sku.trim().isEmpty ? null : _sku.trim(),
              'nombre': _nombre.trim(),
              'marca': _marca.trim().isEmpty ? null : _marca.trim(),
              'modelo': _modelo.trim().isEmpty ? null : _modelo.trim(),
              'anio': _anio.isEmpty ? null : int.tryParse(_anio),
              'descripcion': _descripcion.trim().isEmpty ? null : _descripcion.trim(),
              'foto_url': path,
            }
          ])
          .select('id,nombre')
          .single();

      await _logMovimiento(
        tipo: 'AJUSTE',
        productoId: created['id'].toString(),
        productoNombre: created['nombre'] ?? _nombre.trim(),
        nota: 'CREACION_PRODUCTO',
        payload: {'accion': 'CREACION_PRODUCTO'},
      );

      setState(() {
        _sku = '';
        _nombre = '';
        _marca = '';
        _modelo = '';
        _anio = '';
        _descripcion = '';
        _imageFile = null;
        _imageBytes = null;
      });
      _setMsg('Producto creado correctamente.', ok: true);
    } catch (e) {
      _setMsg('Error al crear producto.', ok: false);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _imageFile = picked;
      _imageBytes = bytes;
    });
  }

  Future<String> _crearContenedor() async {
    final response = await _supabase
        .from('contenedores')
        .insert([
          {'fecha_llegada': DateTime.now().toIso8601String().substring(0, 10)}
        ])
        .select()
        .single();
    _contenedorId = response['id'] as String;
    return _contenedorId!;
  }

  Future<void> _registrarEntrada() async {
    try {
      if (_seleccionado == null) throw Exception('Selecciona un producto.');
      if (_bodegaId == null) throw Exception('Selecciona bodega.');
      if (_cantidadEntrada.isEmpty || int.parse(_cantidadEntrada) <= 0) {
        throw Exception('Cantidad invalida.');
      }
      final contId = _contenedorId ?? await _crearContenedor();
      final cant = int.parse(_cantidadEntrada);
      await _supabase.from('entradas_contenedor').insert([
        {
          'contenedor_id': contId,
          'producto_id': _seleccionado!.id,
          'bodega_id': _bodegaId,
          'cantidad': cant,
        }
      ]);
      await _logMovimiento(
        tipo: 'ENTRADA',
        productoId: _seleccionado!.id,
        productoNombre: _seleccionado!.nombre,
        bodegaDestinoId: _bodegaId,
        cantidad: cant,
        referenciaTipo: 'contenedor',
        referenciaId: contId,
      );
      setState(() => _cantidadEntrada = '');
      _setMsg('Entrada registrada.', ok: true);
      await _seleccionarProducto(_seleccionado!);
    } catch (e) {
      _setMsg('Error registrando entrada.', ok: false);
    }
  }

  Future<void> _registrarVenta() async {
    try {
      if (_seleccionado == null) throw Exception('Selecciona un producto.');
      if (_bodegaId == null) throw Exception('Selecciona bodega.');
      final cant = int.tryParse(_cantidadVenta) ?? 0;
      if (cant <= 0) throw Exception('Cantidad invalida.');
      final stock = _stockBodegas
          .firstWhere(
            (s) => s.bodegaId == _bodegaId,
            orElse: () => StockBodega(bodegaId: 0, bodega: '', stock: 0),
          )
          .stock;
      if (cant > stock) {
        throw Exception('No hay stock suficiente. Disponible: $stock');
      }
      if (_clienteNombre.trim().isEmpty) {
        throw Exception('Nombre del cliente es obligatorio.');
      }

      String? clienteId;
      if (_clienteTelefono.trim().isNotEmpty) {
        final tel = _clienteTelefono.trim();
        final existing = await _supabase
            .from('clientes')
            .select('id')
            .eq('telefono', tel)
            .limit(1);
        if ((existing as List).isNotEmpty) {
          clienteId = existing.first['id'];
        } else {
          final created = await _supabase
              .from('clientes')
              .insert([
                {'nombre': _clienteNombre.trim(), 'telefono': tel}
              ])
              .select()
              .single();
          clienteId = created['id'];
        }
      } else {
        final created = await _supabase
            .from('clientes')
            .insert([
              {'nombre': _clienteNombre.trim()}
            ])
            .select()
            .single();
        clienteId = created['id'];
      }

      final venta = await _supabase
          .from('ventas')
          .insert([
            {'cliente_id': clienteId}
          ])
          .select()
          .single();

      final precio =
          _precioVenta.trim().isEmpty ? null : double.tryParse(_precioVenta);
      await _supabase.from('venta_detalle').insert([
        {
          'venta_id': venta['id'],
          'producto_id': _seleccionado!.id,
          'bodega_id': _bodegaId,
          'cantidad': cant,
          'precio': precio,
        }
      ]);

      await _logMovimiento(
        tipo: 'VENTA',
        productoId: _seleccionado!.id,
        productoNombre: _seleccionado!.nombre,
        bodegaOrigenId: _bodegaId,
        cantidad: cant,
        referenciaTipo: 'venta',
        referenciaId: venta['id'].toString(),
        payload: {
          'cliente': _clienteNombre,
          'telefono': _clienteTelefono,
          'precio': precio,
        },
      );

      setState(() {
        _cantidadVenta = '';
        _precioVenta = '';
      });
      _setMsg('Venta registrada.', ok: true);
      await _seleccionarProducto(_seleccionado!);
    } catch (e) {
      _setMsg('Error registrando venta.', ok: false);
    }
  }

  Future<void> _transferir() async {
    try {
      if (_seleccionado == null) throw Exception('Selecciona un producto.');
      if (_bodegaOrigenId == null || _bodegaDestinoId == null) {
        throw Exception('Selecciona bodegas.');
      }
      if (_bodegaOrigenId == _bodegaDestinoId) {
        throw Exception('Origen y destino no pueden ser iguales.');
      }
      final cant = int.tryParse(_cantidadTransfer) ?? 0;
      if (cant <= 0) throw Exception('Cantidad invalida.');
      final origenStock = _stockBodegas
          .firstWhere(
            (s) => s.bodegaId == _bodegaOrigenId,
            orElse: () => StockBodega(bodegaId: 0, bodega: '', stock: 0),
          )
          .stock;
      if (cant > origenStock) {
        throw Exception('No hay stock suficiente. Disponible: $origenStock');
      }

      final transferencia = await _supabase
          .from('transferencias')
          .insert([
            {
              'observacion': _observacionTransfer.trim().isEmpty
                  ? null
                  : _observacionTransfer.trim()
            }
          ])
          .select()
          .single();

      await _supabase.from('transferencia_detalle').insert([
        {
          'transferencia_id': transferencia['id'],
          'producto_id': _seleccionado!.id,
          'bodega_origen_id': _bodegaOrigenId,
          'bodega_destino_id': _bodegaDestinoId,
          'cantidad': cant,
        }
      ]);

      await _logMovimiento(
        tipo: 'TRANSFERENCIA',
        productoId: _seleccionado!.id,
        productoNombre: _seleccionado!.nombre,
        bodegaOrigenId: _bodegaOrigenId,
        bodegaDestinoId: _bodegaDestinoId,
        cantidad: cant,
        referenciaTipo: 'transferencia',
        referenciaId: transferencia['id'].toString(),
        payload: {'observacion': _observacionTransfer},
      );

      setState(() {
        _cantidadTransfer = '';
        _observacionTransfer = '';
      });
      _setMsg('Transferencia registrada.', ok: true);
      await _seleccionarProducto(_seleccionado!);
    } catch (e) {
      _setMsg('Error registrando transferencia.', ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset('assets/logo-bkn1.png', height: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Bodega',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'Inventario y bodegas',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              constraints: const BoxConstraints(maxWidth: 260),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FB),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E7EF)),
              ),
              child: Text(
                widget.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_msg.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _msgOk
                            ? const Color(0xFFEAF7EF)
                            : const Color(0xFFFFF1F1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _msgOk
                              ? const Color(0xFFBFE6D0)
                              : const Color(0xFFF2C6C6),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _msgOk ? Icons.check_circle : Icons.error_outline,
                            color: _msgOk
                                ? const Color(0xFF146C43)
                                : const Color(0xFFA61B1B),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _msg,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _msgOk
                                    ? const Color(0xFF146C43)
                                    : const Color(0xFFA61B1B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: _tabIndex,
                      children: [
                        _buildBuscarTab(),
                        _buildMovimientosTab(),
                        _buildProductosTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (index) => setState(() => _tabIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded),
            label: 'Buscar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz_rounded),
            label: 'Movimientos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_rounded),
            label: 'Productos',
          ),
        ],
      ),
    );
  }

  Widget _buildBuscarTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buscar producto',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (value) => setState(() => _q = value),
                      decoration: const InputDecoration(
                        hintText: 'Ej: tapa balde ford f150 2020',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _buscar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF36A1C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Buscar'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Resultados', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (_resultados.isEmpty && _q.trim().isNotEmpty)
                const Text('Sin resultados.', style: TextStyle(color: Color(0xFF6B7280))),
              ..._resultados.map(
                (p) => GestureDetector(
                  onTap: () => _seleccionarProducto(p),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _seleccionado?.id == p.id
                          ? const Color(0xFFFFF2E8)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _seleccionado?.id == p.id
                            ? const Color(0xFFF36A1C)
                            : const Color(0xFFE2E7EF),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (p.sku != null) 'SKU: ${p.sku}',
                            if (p.marca != null) 'Marca: ${p.marca}',
                            if (p.modelo != null) 'Modelo: ${p.modelo}',
                            if (p.anio != null) 'Anio: ${p.anio}',
                          ].join(' | '),
                          style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildDetalleProducto(),
      ],
    );
  }

  Widget _buildDetalleProducto() {
    if (_seleccionado == null) {
      return _card(
        child: const Text(
          'Selecciona un producto para ver detalle.',
          style: TextStyle(color: Color(0xFF6B7280)),
        ),
      );
    }
    final total = _stockBodegas.fold<int>(0, (acc, s) => acc + s.stock);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _seleccionado!.nombre,
            style: GoogleFonts.barlowCondensed(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              'SKU: ${_seleccionado!.sku ?? '-'}',
              'Marca: ${_seleccionado!.marca ?? '-'}',
              'Modelo: ${_seleccionado!.modelo ?? '-'}',
              'Anio: ${_seleccionado!.anio ?? '-'}',
            ].join(' | '),
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6FB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Stock total', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('$total', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                ..._stockBodegas.map(
                  (s) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E7EF)),
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.bodega),
                        Text('${s.stock}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_fotoSignedUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                _fotoSignedUrl!,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 200,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF3FA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text('Sin foto', style: TextStyle(color: Color(0xFF6B7280))),
            ),
          const SizedBox(height: 16),
          const Text('Ventas recientes', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_ventasRecientes.isEmpty)
            const Text('No hay ventas registradas.', style: TextStyle(color: Color(0xFF6B7280)))
          else
            Column(
              children: _ventasRecientes
                  .map(
                    (v) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E7EF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.cliente ?? 'Sin cliente',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${v.fecha.toLocal()} | ${v.bodega} | Cant: ${v.cantidad}'
                            '${v.precio != null ? ' | \$${v.precio}' : ''}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildMovimientosTab() {
    final disabled = _seleccionado == null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Registrar llegada',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (disabled)
                const Text('Selecciona un producto en Buscar.',
                    style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 8),
              _dropdownBodega(
                label: 'Bodega',
                value: _bodegaId,
                onChanged: disabled ? null : (v) => setState(() => _bodegaId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                keyboardType: TextInputType.number,
                onChanged: (value) => setState(() => _cantidadEntrada = value),
                decoration: const InputDecoration(labelText: 'Cantidad llegada'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: disabled ? null : _registrarEntrada,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF36A1C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Registrar llegada'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Registrar venta',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (disabled)
                const Text('Selecciona un producto en Buscar.',
                    style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 8),
              TextField(
                enabled: !disabled,
                onChanged: (value) => setState(() => _clienteNombre = value),
                decoration: const InputDecoration(labelText: 'Cliente (nombre) *'),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                onChanged: (value) => setState(() => _clienteTelefono = value),
                decoration: const InputDecoration(labelText: 'Telefono (opcional)'),
              ),
              const SizedBox(height: 10),
              _dropdownBodega(
                label: 'Bodega (de donde sale)',
                value: _bodegaId,
                onChanged: disabled ? null : (v) => setState(() => _bodegaId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                keyboardType: TextInputType.number,
                onChanged: (value) => setState(() => _cantidadVenta = value),
                decoration: const InputDecoration(labelText: 'Cantidad *'),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                keyboardType: TextInputType.number,
                onChanged: (value) => setState(() => _precioVenta = value),
                decoration: const InputDecoration(labelText: 'Precio (opcional)'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: disabled ? null : _registrarVenta,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF36A1C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Guardar venta'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Transferir entre bodegas',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (disabled)
                const Text('Selecciona un producto en Buscar.',
                    style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 8),
              _dropdownBodega(
                label: 'Bodega origen',
                value: _bodegaOrigenId,
                onChanged: disabled ? null : (v) => setState(() => _bodegaOrigenId = v),
              ),
              const SizedBox(height: 10),
              _dropdownBodega(
                label: 'Bodega destino',
                value: _bodegaDestinoId,
                onChanged: disabled ? null : (v) => setState(() => _bodegaDestinoId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                keyboardType: TextInputType.number,
                onChanged: (value) => setState(() => _cantidadTransfer = value),
                decoration: const InputDecoration(labelText: 'Cantidad'),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: !disabled,
                onChanged: (value) => setState(() => _observacionTransfer = value),
                decoration: const InputDecoration(labelText: 'Observacion (opcional)'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: disabled ? null : _transferir,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF36A1C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Transferir'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductosTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Crear producto',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              _dropdownCategoria(),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _nombre = value),
                decoration: const InputDecoration(labelText: 'Nombre *'),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _sku = value),
                decoration: const InputDecoration(labelText: 'SKU (opcional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _marca = value),
                decoration: const InputDecoration(labelText: 'Marca'),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _modelo = value),
                decoration: const InputDecoration(labelText: 'Modelo'),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _anio = value),
                decoration: const InputDecoration(labelText: 'Anio'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => setState(() => _descripcion = value),
                decoration: const InputDecoration(labelText: 'Descripcion'),
                minLines: 2,
                maxLines: 4,
              ),
              const SizedBox(height: 10),
              const Text('Foto (obligatoria)',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Seleccionar foto'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B1E33),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (_imageFile != null)
                    Text(
                      _imageFile!.name,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    ),
                ],
              ),
              if (_imageBytes != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _imageBytes!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading ? null : _crearProducto,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF36A1C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(_loading ? 'Guardando...' : 'Crear producto'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E7EF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0B1E33),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _dropdownBodega({
    required String label,
    required int? value,
    required ValueChanged<int?>? onChanged,
  }) {
    return DropdownButtonFormField<int>(
      value: value,
      items: _bodegas
          .map((b) => DropdownMenuItem<int>(
                value: b.id,
                child: Text(b.nombre),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _dropdownCategoria() {
    return DropdownButtonFormField<int>(
      value: _categoriaId,
      items: _categorias
          .map((c) => DropdownMenuItem<int>(
                value: c.id,
                child: Text(c.nombre),
              ))
          .toList(),
      onChanged: (value) => setState(() => _categoriaId = value),
      decoration: const InputDecoration(labelText: 'Categoria general'),
    );
  }
}

class _ActorInfo {
  _ActorInfo({required this.userId, required this.email, required this.rol});

  final String userId;
  final String? email;
  final String rol;
}

class Categoria {
  Categoria({required this.id, required this.nombre});

  final int id;
  final String nombre;
}

class Bodega {
  Bodega({required this.id, required this.nombre});

  final int id;
  final String nombre;
}

class Producto {
  Producto({
    required this.id,
    required this.nombre,
    required this.sku,
    required this.marca,
    required this.modelo,
    required this.anio,
    required this.fotoUrl,
  });

  final String id;
  final String nombre;
  final String? sku;
  final String? marca;
  final String? modelo;
  final int? anio;
  final String? fotoUrl;

  factory Producto.fromMap(Map<String, dynamic> map) {
    return Producto(
      id: map['id'].toString(),
      nombre: map['nombre'] ?? '',
      sku: map['sku'],
      marca: map['marca'],
      modelo: map['modelo'],
      anio: map['anio'] == null ? null : (map['anio'] as num).toInt(),
      fotoUrl: map['foto_url'],
    );
  }
}

class StockBodega {
  StockBodega({required this.bodegaId, required this.bodega, required this.stock});

  final int bodegaId;
  final String bodega;
  final int stock;
}

class VentaReciente {
  VentaReciente({
    required this.fecha,
    required this.cliente,
    required this.telefono,
    required this.bodega,
    required this.cantidad,
    required this.precio,
  });

  final DateTime fecha;
  final String? cliente;
  final String? telefono;
  final String bodega;
  final int cantidad;
  final double? precio;

  factory VentaReciente.fromMap(Map<String, dynamic> map) {
    return VentaReciente(
      fecha: DateTime.tryParse(map['fecha'].toString()) ?? DateTime.now(),
      cliente: map['cliente'],
      telefono: map['telefono'],
      bodega: map['bodega'] ?? '-',
      cantidad: (map['cantidad'] as num).toInt(),
      precio: map['precio'] == null ? null : (map['precio'] as num).toDouble(),
    );
  }
}
