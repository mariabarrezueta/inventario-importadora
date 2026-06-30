import { useEffect, useMemo, useState } from "react";
import { supabase } from "./supabaseClient";
import "./App.css";

type Categoria = { id: number; nombre: string };

type Producto = {
  id: string;
  nombre: string;
  sku: string | null;
  marca: string | null;
  modelo: string | null;
  anio: number | null;
  foto_url: string | null; // aqui guardamos el path del storage
};

type StockBodega = {
  bodega_id: number;
  bodega: string;
  stock: number;
};

type ManagedUser = {
  id: string;
  email: string | null;
  rol: "admin" | "worker";
  created_at: string | null;
};

export default function App() {
  const [userEmail, setUserEmail] = useState<string | null>(null);

  // login
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  // catalogo
  const [categorias, setCategorias] = useState<Categoria[]>([]);
  const [categoriaId, setCategoriaId] = useState<number | null>(null);

  // producto form
  const [sku, setSku] = useState("");
  const [nombre, setNombre] = useState("");
  const [marca, setMarca] = useState("");
  const [modelo, setModelo] = useState("");
  const [anio, setAnio] = useState<string>("");
  const [descripcion, setDescripcion] = useState("");
  const [file, setFile] = useState<File | null>(null);

  // busqueda
  const [q, setQ] = useState("");
  const [resultados, setResultados] = useState<Producto[]>([]);
  const [seleccionado, setSeleccionado] = useState<Producto | null>(null);
  const [stockBodegas, setStockBodegas] = useState<StockBodega[]>([]);
  const [fotoSignedUrl, setFotoSignedUrl] = useState<string | null>(null);
  const [contenedorId, setContenedorId] = useState<string | null>(null);
  const [cantidadEntrada, setCantidadEntrada] = useState("");
  const [bodegas, setBodegas] = useState<{ id: number; nombre: string }[]>([]);
  const [bodegaId, setBodegaId] = useState<number | null>(null);
  const [clienteNombre, setClienteNombre] = useState("");
  const [clienteTelefono, setClienteTelefono] = useState("");
  const [cantidadVenta, setCantidadVenta] = useState("");
  const [precioVenta, setPrecioVenta] = useState("");
  const [ventasRecientes, setVentasRecientes] = useState<any[]>([]);
  const [bodegaOrigenId, setBodegaOrigenId] = useState<number | null>(null);
  const [bodegaDestinoId, setBodegaDestinoId] = useState<number | null>(null);
  const [cantidadTransfer, setCantidadTransfer] = useState("");
  const [observacionTransfer, setObservacionTransfer] = useState("");

  const [msg, setMsg] = useState<string>("");
  const [loading, setLoading] = useState(false);
  const [activeTab, setActiveTab] = useState<
    "buscar" | "operaciones" | "movimientos" | "productos" | "usuarios"
  >("buscar");
  const [userRole, setUserRole] = useState<"admin" | "worker" | null>(null);
  const [profileEmail, setProfileEmail] = useState<string | null>(null);
  const [movimientosRows, setMovimientosRows] = useState<any[]>([]);
  const [movimientosQuery, setMovimientosQuery] = useState("");
  const [movimientosLoading, setMovimientosLoading] = useState(false);
  const [newUserEmail, setNewUserEmail] = useState("");
  const [newUserPassword, setNewUserPassword] = useState("");
  const [newUserRol, setNewUserRol] = useState<"admin" | "worker">("worker");
  const [createUserMsg, setCreateUserMsg] = useState("");
  const [createUserLoading, setCreateUserLoading] = useState(false);
  const [managedUsers, setManagedUsers] = useState<ManagedUser[]>([]);
  const [usersLoading, setUsersLoading] = useState(false);
  const [usersMsg, setUsersMsg] = useState("");
  const [deletingUserId, setDeletingUserId] = useState<string | null>(null);

  const isLoggedIn = useMemo(() => !!userEmail, [userEmail]);

  useEffect(() => {
    supabase.auth.getUser().then(({ data }) => setUserEmail(data.user?.email ?? null));
    const { data: sub } = supabase.auth.onAuthStateChange((_event, session) => {
      setUserEmail(session?.user?.email ?? null);
    });
    return () => sub.subscription.unsubscribe();
  }, []);

  useEffect(() => {
    if (!isLoggedIn) return;

    (async () => {
      const { data, error } = await supabase
        .from("categorias_generales")
        .select("id,nombre")
        .order("id");
      if (error) {
        setMsg(error.message);
        return;
      }
      setCategorias(data ?? []);
      if (data?.length) setCategoriaId(data[0].id);

      const { data: bds, error: bdsErr } = await supabase
        .from("bodegas")
        .select("id,nombre")
        .order("id");
      if (bdsErr) {
        setMsg(bdsErr.message);
        return;
      }
      const normalizedBodegas = (bds ?? []).map((b: any) => ({
        id: Number(b.id),
        nombre: b.nombre,
      }));
      setBodegas(normalizedBodegas);
      if (normalizedBodegas.length) setBodegaId(normalizedBodegas[0].id);
      if (normalizedBodegas.length) {
        setBodegaOrigenId(normalizedBodegas[0].id);
        setBodegaDestinoId(
          normalizedBodegas.length > 1 ? normalizedBodegas[1].id : normalizedBodegas[0].id
        );
      }

      const { data: userRes } = await supabase.auth.getUser();
      const user = userRes.user;
      if (user) {
        const { data: prof, error: profErr } = await supabase
          .from("profiles")
          .select("rol,email")
          .eq("user_id", user.id)
          .single();
        if (!profErr) {
          setUserRole((prof?.rol as "admin" | "worker") ?? "worker");
          setProfileEmail(prof?.email ?? user.email ?? null);
        } else {
          setUserRole("worker");
          setProfileEmail(user.email ?? null);
        }
      }
    })();
  }, [isLoggedIn]);

  useEffect(() => {
    if (!isLoggedIn) {
      setUserRole(null);
      setProfileEmail(null);
      return;
    }
    if (userRole !== "admin" && (activeTab === "movimientos" || activeTab === "usuarios")) {
      setActiveTab("buscar");
    }
  }, [isLoggedIn, userRole, activeTab]);

  async function login() {
    setMsg("");
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) setMsg(error.message);
  }

  async function logout() {
    await supabase.auth.signOut();
    setSeleccionado(null);
    setResultados([]);
    setStockBodegas([]);
    setFotoSignedUrl(null);
    setContenedorId(null);
    setCantidadEntrada("");
    setBodegas([]);
    setBodegaId(null);
    setClienteNombre("");
    setClienteTelefono("");
    setCantidadVenta("");
    setPrecioVenta("");
    setVentasRecientes([]);
    setBodegaOrigenId(null);
    setBodegaDestinoId(null);
    setCantidadTransfer("");
    setObservacionTransfer("");
    setUserRole(null);
    setProfileEmail(null);
    setMovimientosRows([]);
    setMovimientosQuery("");
    setNewUserEmail("");
    setNewUserPassword("");
    setNewUserRol("worker");
    setCreateUserMsg("");
    setCreateUserLoading(false);
    setManagedUsers([]);
    setUsersLoading(false);
    setUsersMsg("");
    setDeletingUserId(null);
  }

  async function subirImagen(): Promise<string> {
    if (!file) throw new Error("Debes seleccionar una foto (obligatorio).");

    const ext = file.name.split(".").pop();
    const safeName = `${crypto.randomUUID()}.${ext}`;

    const { error: upErr } = await supabase.storage
      .from("product-images")
      .upload(safeName, file, { upsert: false });

    if (upErr) throw upErr;

    return safeName; // path
  }

  async function crearProducto() {
    try {
      setMsg("");
      setLoading(true);

      if (!categoriaId) throw new Error("Selecciona una categoria.");
      if (!nombre.trim()) throw new Error("Nombre es obligatorio.");
      if (!file) throw new Error("Foto obligatoria (producto nuevo).");

      const path = await subirImagen();

      const { data: created, error } = await supabase
        .from("productos")
        .insert([
          {
            categoria_id: categoriaId,
            sku: sku.trim() || null,
            nombre: nombre.trim(),
            marca: marca.trim() || null,
            modelo: modelo.trim() || null,
            anio: anio ? Number(anio) : null,
            descripcion: descripcion.trim() || null,
            foto_url: path,
          },
        ])
        .select("id,nombre")
        .single();

      if (error) throw error;

      await logMovimiento({
        tipo: "AJUSTE",
        productoId: created?.id,
        productoNombre: created?.nombre ?? nombre.trim(),
        nota: "CREACION_PRODUCTO",
        payload: { accion: "CREACION_PRODUCTO" },
      });

      setMsg("OK Producto creado correctamente.");
      setSku("");
      setNombre("");
      setMarca("");
      setModelo("");
      setAnio("");
      setDescripcion("");
      setFile(null);
      const inp = document.getElementById("fileInput") as HTMLInputElement | null;
      if (inp) inp.value = "";
    } catch (e: any) {
      setMsg(`ERROR ${e.message ?? "Error"}`);
    } finally {
      setLoading(false);
    }
  }

  async function buscar() {
    try {
      setMsg("");
      setSeleccionado(null);
      setStockBodegas([]);
      setFotoSignedUrl(null);
      setVentasRecientes([]);
      setCantidadTransfer("");
      setObservacionTransfer("");

      const query = q.trim();
      if (!query) {
        setResultados([]);
        return;
      }

      const { data, error } = await supabase.rpc("buscar_productos", { q: query });
      if (error) throw error;

      setResultados((data ?? []) as Producto[]);
    } catch (e: any) {
      setMsg(`ERROR ${e.message ?? "Error"}`);
    }
  }

  async function seleccionarProducto(p: Producto) {
    setSeleccionado(p);
    setFotoSignedUrl(null);
    setStockBodegas([]);
    setVentasRecientes([]);
    setCantidadTransfer("");
    setObservacionTransfer("");

    const { data: sb, error: sbErr } = await supabase
      .from("v_stock_por_bodega")
      .select("bodega_id,bodega,stock")
      .eq("producto_id", p.id)
      .order("bodega_id");

    if (sbErr) {
      setMsg(`ERROR ${sbErr.message}`);
      return;
    }
    const normalizedStock = (sb ?? []).map((s: any) => ({
      bodega_id: Number(s.bodega_id),
      bodega: s.bodega,
      stock: Number(s.stock ?? 0),
    })) as StockBodega[];
    setStockBodegas(normalizedStock);

    if (p.foto_url) {
      const { data, error } = await supabase.storage
        .from("product-images")
        .createSignedUrl(p.foto_url, 60 * 60);

      if (!error) setFotoSignedUrl(data?.signedUrl ?? null);
    }

    const { data: vr, error: vrErr } = await supabase
      .from("v_ventas_por_producto")
      .select("fecha,cliente,telefono,bodega,cantidad,precio")
      .eq("producto_id", p.id)
      .order("fecha", { ascending: false })
      .limit(10);

    if (!vrErr) setVentasRecientes(vr ?? []);
  }

  async function crearContenedor(): Promise<string> {
    const { data, error } = await supabase
      .from("contenedores")
      .insert([{ fecha_llegada: new Date().toISOString().substring(0, 10) }])
      .select()
      .single();

    if (error) throw error;
    const id = data.id as string;
    setContenedorId(id);
    return id;
  }

  async function registrarEntrada() {
    try {
      setMsg("");
      if (!seleccionado) throw new Error("Selecciona un producto.");
      let contId = contenedorId;
      if (!contId) contId = await crearContenedor();
      if (bodegaId === null || Number.isNaN(bodegaId)) {
        throw new Error("Selecciona bodega.");
      }
      if (!cantidadEntrada || Number(cantidadEntrada) <= 0) {
        throw new Error("Cantidad invalida.");
      }

      const { error } = await supabase.from("entradas_contenedor").insert([
        {
          contenedor_id: contId,
          producto_id: seleccionado.id,
          bodega_id: Number(bodegaId),
          cantidad: Number(cantidadEntrada),
        },
      ]);

      if (error) throw error;

      await logMovimiento({
        tipo: "ENTRADA",
        productoId: seleccionado.id,
        productoNombre: seleccionado.nombre,
        bodegaDestinoId: Number(bodegaId),
        cantidad: Number(cantidadEntrada),
        referenciaTipo: "contenedor",
        referenciaId: contId,
      });

      setCantidadEntrada("");
      setMsg("OK Entrada registrada.");
      await seleccionarProducto(seleccionado);
    } catch (e: any) {
      setMsg(`ERROR ${e.message ?? "Error"}`);
    }
  }

  async function registrarVenta() {
    try {
      setMsg("");
      if (!seleccionado) throw new Error("Selecciona un producto.");
      if (bodegaId === null || Number.isNaN(bodegaId)) {
        throw new Error("Selecciona bodega.");
      }

      const cant = Number(cantidadVenta);
      if (!cantidadVenta || Number.isNaN(cant) || cant <= 0) {
        throw new Error("Cantidad invalida.");
      }

      const nombreCli = clienteNombre.trim();
      if (!nombreCli) throw new Error("Nombre del cliente es obligatorio.");

      const precio = precioVenta ? Number(precioVenta) : null;
      const { error: vErr } = await supabase.rpc("registrar_venta", {
        p_producto_id: seleccionado.id,
        p_bodega_id: Number(bodegaId),
        p_cantidad: cant,
        p_cliente_nombre: nombreCli,
        p_cliente_telefono: clienteTelefono.trim() || null,
        p_precio: precio,
      });
      if (vErr) throw vErr;

      setCantidadVenta("");
      setPrecioVenta("");
      setMsg("OK Venta registrada.");
      await seleccionarProducto(seleccionado);
    } catch (e: any) {
      setMsg(`ERROR ${e.message ?? "Error"}`);
    }
  }

  async function transferir() {
    try {
      setMsg("");
      if (!seleccionado) throw new Error("Selecciona un producto.");
      if (
        bodegaOrigenId === null ||
        bodegaDestinoId === null ||
        Number.isNaN(bodegaOrigenId) ||
        Number.isNaN(bodegaDestinoId)
      ) {
        throw new Error("Selecciona bodegas.");
      }
      if (bodegaOrigenId === bodegaDestinoId) {
        throw new Error("Origen y destino no pueden ser iguales.");
      }

      const cant = Number(cantidadTransfer);
      if (!cantidadTransfer || Number.isNaN(cant) || cant <= 0) {
        throw new Error("Cantidad invalida.");
      }

      const { error: tErr } = await supabase.rpc("registrar_transferencia", {
        p_producto_id: seleccionado.id,
        p_bodega_origen_id: Number(bodegaOrigenId),
        p_bodega_destino_id: Number(bodegaDestinoId),
        p_cantidad: cant,
        p_observacion: observacionTransfer.trim() || null,
      });
      if (tErr) throw tErr;

      setCantidadTransfer("");
      setObservacionTransfer("");
      setMsg("OK Transferencia registrada.");
      await seleccionarProducto(seleccionado);
    } catch (e: any) {
      setMsg(`ERROR ${e.message ?? "Error"}`);
    }
  }

  async function logMovimiento(input: {
    tipo: "ENTRADA" | "VENTA" | "TRANSFERENCIA" | "AJUSTE";
    productoId?: string;
    productoNombre?: string;
    bodegaOrigenId?: number | null;
    bodegaDestinoId?: number | null;
    cantidad?: number | null;
    referenciaTipo?: string | null;
    referenciaId?: string | null;
    nota?: string | null;
    payload?: any;
  }) {
    try {
      const { data: userRes } = await supabase.auth.getUser();
      const user = userRes.user;
      if (!user) return;

      let actorEmail = profileEmail ?? user.email ?? null;
      let actorRol = userRole ?? "worker";

      if (!profileEmail || !userRole) {
        const { data: prof } = await supabase
          .from("profiles")
          .select("rol,email")
          .eq("user_id", user.id)
          .single();
        if (prof) {
          actorEmail = prof.email ?? actorEmail;
          actorRol = (prof.rol as "admin" | "worker") ?? actorRol;
        }
      }

      await supabase.from("movimientos").insert([
        {
          actor_user_id: user.id,
          actor_email: actorEmail,
          actor_rol: actorRol,
          tipo: input.tipo,
          producto_id: input.productoId ?? null,
          producto_nombre: input.productoNombre ?? null,
          bodega_origen_id: input.bodegaOrigenId ?? null,
          bodega_destino_id: input.bodegaDestinoId ?? null,
          cantidad: input.cantidad ?? null,
          referencia_tipo: input.referenciaTipo ?? null,
          referencia_id: input.referenciaId ?? null,
          nota: input.nota ?? null,
          payload: input.payload ?? null,
        },
      ]);
    } catch {
      // no-op: logging should not break the main flow
    }
  }

  async function cargarMovimientos() {
    try {
      setMovimientosLoading(true);
      let query = supabase
        .from("movimientos")
        .select(
          "fecha,tipo,actor_email,actor_rol,producto_nombre,cantidad,bodega_origen_id,bodega_destino_id,nota,payload"
        )
        .order("fecha", { ascending: false })
        .limit(200);

      if (movimientosQuery.trim()) {
        query = query.ilike("producto_nombre", `%${movimientosQuery.trim()}%`);
      }

      const { data, error } = await query;
      if (!error) setMovimientosRows(data ?? []);
    } finally {
      setMovimientosLoading(false);
    }
  }


  async function cargarUsuarios() {
    try {
      setUsersMsg("");
      setUsersLoading(true);

      const { data, error } = await supabase.functions.invoke("list-users");
      if (error) throw new Error(error.message || "Error listando usuarios");

      const users = Array.isArray(data?.users) ? data.users : [];
      setManagedUsers(users as ManagedUser[]);
    } catch (e: any) {
      setUsersMsg(`ERROR ${e?.message ?? "Error"}`);
    } finally {
      setUsersLoading(false);
    }
  }

async function crearUsuario() {
  try {
    setCreateUserMsg("");
    setCreateUserLoading(true);

    if (!newUserEmail.trim() || !newUserPassword.trim()) {
      throw new Error("Email y contraseña son obligatorios.");
    }

    // Confirmar sesión
    const { data: sessionRes, error: sessionErr } = await supabase.auth.getSession();
    if (sessionErr) throw sessionErr;
    if (!sessionRes.session) {
      throw new Error("No hay sesión activa. Cierra sesión y vuelve a entrar.");
    }

    // Invocar función (supabase-js pone apikey + Authorization automáticamente)
    const { error } = await supabase.functions.invoke("create-user", {
      body: {
        email: newUserEmail.trim(),
        password: newUserPassword,
        rol: newUserRol,
      },
    });

    if (error) {
      throw new Error(error.message || "Error invocando create-user");
    }

    setCreateUserMsg("OK Usuario creado.");
    setNewUserEmail("");
    setNewUserPassword("");
    setNewUserRol("worker");
    await cargarUsuarios();
  } catch (e: any) {
    setCreateUserMsg(`ERROR ${e?.message ?? "Error"}`);
  } finally {
    setCreateUserLoading(false);
  }
}

  async function eliminarUsuario(userId: string) {
    try {
      setUsersMsg("");
      setDeletingUserId(userId);

      const { error } = await supabase.functions.invoke("delete-user", {
        body: { userId },
      });

      if (error) {
        throw new Error(error.message || "Error eliminando usuario");
      }

      setUsersMsg("OK Usuario eliminado.");
      await cargarUsuarios();
    } catch (e: any) {
      setUsersMsg(`ERROR ${e?.message ?? "Error"}`);
    } finally {
      setDeletingUserId(null);
    }
  }


  useEffect(() => {
    if (activeTab === "movimientos" && userRole === "admin") {
      cargarMovimientos();
    }
  }, [activeTab, userRole]);

  useEffect(() => {
    if (activeTab === "usuarios" && userRole === "admin") {
      cargarUsuarios();
    }
  }, [activeTab, userRole]);

  const stockTotal = stockBodegas.reduce((acc, x) => acc + (x.stock ?? 0), 0);
  const msgTone = msg.startsWith("OK") ? "success" : "error";
  const operacionesDisabled = !seleccionado;
  const isAdmin = userRole === "admin";

  const bodegaNombre = (id?: number | string | null) => {
    if (id === null || id === undefined) return "-";
    const parsed = Number(id);
    return bodegas.find((b) => b.id === parsed)?.nombre ?? "-";
  };

  return (
    <div className="app">
      <header className="topbar">
        <div className="brand">
          <img
            className="brand-logo"
            src="/logo-bkn1.png"
            alt="PROIMPORT"
            onError={(e) => {
              e.currentTarget.style.display = "none";
            }}
          />
          <div>
            <div className="brand-title"> Control de Bodegas</div>
            <div className="brand-subtitle">Inventario y control de bodegas</div>
          </div>
        </div>
        {userEmail && (
          <div className="topbar-actions">
            <div className="user-pill">
              <span className="dot" />
              <span>{userEmail}</span>
            </div>
            <button className="btn ghost" onClick={logout}>
              Cerrar sesion
            </button>
          </div>
        )}
      </header>

      {!userEmail ? (
        <div className="center">
          <div className="card login-card">
            <h2>Iniciar sesion</h2>
            <p className="muted">Acceso al panel de inventario.</p>
            {msg && <div className={`msg ${msgTone}`}>{msg}</div>}
            <label className="label">Email</label>
            <input
              className="input"
              placeholder="correo@empresa.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
            <label className="label">Contrasena</label>
            <input
              className="input"
              placeholder="********"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
            />
            <button className="btn primary" onClick={login}>
              Ingresar
            </button>
          </div>
        </div>
      ) : (
        <div className="layout">
          <aside className="sidebar">
            <nav className="menu">
              <button
                className={`menu-btn ${activeTab === "buscar" ? "active" : ""}`}
                onClick={() => setActiveTab("buscar")}
              >
                Busqueda
              </button>
              <button
                className={`menu-btn ${activeTab === "operaciones" ? "active" : ""}`}
                onClick={() => setActiveTab("operaciones")}
              >
                Operaciones
              </button>
              {isAdmin && (
                <button
                  className={`menu-btn ${activeTab === "movimientos" ? "active" : ""}`}
                  onClick={() => setActiveTab("movimientos")}
                >
                  Movimientos
                </button>
              )}
              {isAdmin && (
                <button
                  className={`menu-btn ${activeTab === "usuarios" ? "active" : ""}`}
                  onClick={() => setActiveTab("usuarios")}
                >
                  Usuarios
                </button>
              )}
              <button
                className={`menu-btn ${activeTab === "productos" ? "active" : ""}`}
                onClick={() => setActiveTab("productos")}
              >
                Productos
              </button>
            </nav>

            <div className="card search-card">
              <div className="card-header">
                <div>
                  <h3>Buscar producto</h3>
                  <p className="muted">Filtra por nombre, SKU o modelo.</p>
                </div>
              </div>
              <div className="search-row">
                <input
                  className="input"
                  placeholder="Ej: tapa balde ford f150 2020"
                  value={q}
                  onChange={(e) => setQ(e.target.value)}
                />
                <button className="btn primary" onClick={buscar}>
                  Buscar
                </button>
              </div>

              <div className="results">
                {resultados.length === 0 && q.trim() ? (
                  <p className="muted">Sin resultados.</p>
                ) : (
                  resultados.map((p) => (
                    <div
                      key={p.id}
                      onClick={() => seleccionarProducto(p)}
                      className={`result-item ${seleccionado?.id === p.id ? "active" : ""}`}
                    >
                      <div className="result-title">{p.nombre}</div>
                      <div className="result-meta">
                        {p.sku ? `SKU: ${p.sku} | ` : ""}
                        {p.marca ? `Marca: ${p.marca} | ` : ""}
                        {p.modelo ? `Modelo: ${p.modelo} | ` : ""}
                        {p.anio ? `Anio: ${p.anio}` : ""}
                      </div>
                    </div>
                  ))
                )}
              </div>
            </div>

            <div className="card selected-card">
              <div className="card-header">
                <h4>Producto activo</h4>
                {seleccionado?.sku && <span className="pill">SKU {seleccionado.sku}</span>}
              </div>
              {!seleccionado ? (
                <p className="muted">Selecciona un producto para empezar.</p>
              ) : (
                <>
                  <div className="selected-name">{seleccionado.nombre}</div>
                  <div className="selected-meta">
                    {seleccionado.marca ? `Marca: ${seleccionado.marca}` : "Marca: -"}
                  </div>
                  <div className="selected-meta">
                    {seleccionado.modelo ? `Modelo: ${seleccionado.modelo}` : "Modelo: -"}
                  </div>
                  <div className="stock-inline">
                    <span>Stock total</span>
                    <strong>{stockTotal}</strong>
                  </div>
                </>
              )}
            </div>
          </aside>

          <section className="content">
            {msg && <div className={`msg ${msgTone}`}>{msg}</div>}

            {activeTab === "buscar" && (
              <div className="card detail-card">
                <div className="card-header">
                  <div>
                    <h3>Detalle del producto</h3>
                    <p className="muted">Stock por bodega y ventas recientes.</p>
                  </div>
                </div>
                {!seleccionado ? (
                  <div className="empty-state">
                    <div className="empty-title">Sin producto seleccionado</div>
                    <p className="muted">
                      Usa la busqueda para elegir un producto y ver su informacion.
                    </p>
                  </div>
                ) : (
                  <>
                    <div className="detail-grid">
                      <div className="detail-main">
                        <div className="product-title">{seleccionado.nombre}</div>
                        <div className="product-meta">
                          {seleccionado.sku ? `SKU: ${seleccionado.sku}` : "SKU: -"} |{" "}
                          {seleccionado.marca
                            ? `Marca: ${seleccionado.marca}`
                            : "Marca: -"} |{" "}
                          {seleccionado.modelo
                            ? `Modelo: ${seleccionado.modelo}`
                            : "Modelo: -"} |{" "}
                          {seleccionado.anio ? `Anio: ${seleccionado.anio}` : "Anio: -"}
                        </div>

                        <div className="stock-panel">
                          <div className="stock-total">
                            <span>Stock total</span>
                            <strong>{stockTotal}</strong>
                          </div>
                          <div className="stock-list">
                            {stockBodegas.map((s) => (
                              <div key={s.bodega_id} className="stock-item">
                                <span>{s.bodega}</span>
                                <strong>{s.stock}</strong>
                              </div>
                            ))}
                          </div>
                        </div>
                      </div>

                      <div className="detail-media">
                        {fotoSignedUrl ? (
                          <img className="product-image" src={fotoSignedUrl} alt="Producto" />
                        ) : (
                          <div className="media-placeholder">Sin foto</div>
                        )}
                      </div>
                    </div>

                    <div className="sales-card">
                      <div className="card-header">
                        <h4>Ventas recientes</h4>
                      </div>
                      {ventasRecientes.length === 0 ? (
                        <p className="muted">No hay ventas registradas.</p>
                      ) : (
                        <div className="sales-grid">
                          {ventasRecientes.map((v, idx) => (
                            <div key={idx} className="sale-item">
                              <div className="sale-title">
                                <strong>{v.cliente ?? "Sin cliente"}</strong>
                                {v.telefono ? ` | ${v.telefono}` : ""}
                              </div>
                              <div className="sale-meta">
                                {new Date(v.fecha).toLocaleString()} | {v.bodega} | Cant:{" "}
                                {v.cantidad}
                                {v.precio ? ` | $${v.precio}` : ""}
                              </div>
                            </div>
                          ))}
                        </div>
                      )}
                    </div>
                  </>
                )}
              </div>
            )}

            {activeTab === "operaciones" && (
              <div className="stack">
                <div className="card">
                  <div className="card-header">
                    <div>
                      <h3>Registrar llegada</h3>
                      <p className="muted">Contenedor y entradas a bodega.</p>
                    </div>
                  </div>
                  {operacionesDisabled && (
                    <p className="muted">Selecciona un producto en Busqueda.</p>
                  )}
                  <div className="form-grid">
                    <div>
                      <label className="label">Bodega</label>
                      <select
                        className="select"
                        disabled={operacionesDisabled}
                        value={bodegaId ?? ""}
                        onChange={(e) => setBodegaId(Number(e.target.value))}
                      >
                        {bodegas.map((b) => (
                          <option key={b.id} value={b.id}>
                            {b.nombre}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="label">Cantidad llegada</label>
                      <input
                        className="input"
                        type="number"
                        min={1}
                        disabled={operacionesDisabled}
                        value={cantidadEntrada}
                        onChange={(e) => setCantidadEntrada(e.target.value)}
                      />
                    </div>
                    <button
                      className="btn primary"
                      onClick={registrarEntrada}
                      disabled={operacionesDisabled}
                    >
                      Registrar llegada
                    </button>
                  </div>
                </div>

                <div className="card">
                  <div className="card-header">
                    <div>
                      <h3>Registrar venta</h3>
                      <p className="muted">Descuento automatico de stock.</p>
                    </div>
                  </div>
                  {operacionesDisabled && (
                    <p className="muted">Selecciona un producto en Busqueda.</p>
                  )}
                  <div className="form-grid">
                    <div>
                      <label className="label">Cliente (nombre) *</label>
                      <input
                        className="input"
                        disabled={operacionesDisabled}
                        value={clienteNombre}
                        onChange={(e) => setClienteNombre(e.target.value)}
                        placeholder="Ej: Juan Perez"
                      />
                    </div>
                    <div>
                      <label className="label">Telefono (opcional)</label>
                      <input
                        className="input"
                        disabled={operacionesDisabled}
                        value={clienteTelefono}
                        onChange={(e) => setClienteTelefono(e.target.value)}
                        placeholder="Ej: 0999999999"
                      />
                    </div>
                    <div>
                      <label className="label">Bodega (de donde sale)</label>
                      <select
                        className="select"
                        disabled={operacionesDisabled}
                        value={bodegaId ?? ""}
                        onChange={(e) => setBodegaId(Number(e.target.value))}
                      >
                        {bodegas.map((b) => (
                          <option key={b.id} value={b.id}>
                            {b.nombre}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="label">Cantidad *</label>
                      <input
                        className="input"
                        type="number"
                        min={1}
                        disabled={operacionesDisabled}
                        value={cantidadVenta}
                        onChange={(e) => setCantidadVenta(e.target.value)}
                      />
                    </div>
                    <div>
                      <label className="label">Precio (opcional)</label>
                      <input
                        className="input"
                        type="number"
                        min={0}
                        disabled={operacionesDisabled}
                        value={precioVenta}
                        onChange={(e) => setPrecioVenta(e.target.value)}
                      />
                    </div>
                    <button
                      className="btn primary"
                      onClick={registrarVenta}
                      disabled={operacionesDisabled}
                    >
                      Guardar venta
                    </button>
                  </div>
                </div>

                <div className="card">
                  <div className="card-header">
                    <div>
                      <h3>Transferir entre bodegas</h3>
                      <p className="muted">Movimiento de stock entre bodegas.</p>
                    </div>
                  </div>
                  {operacionesDisabled && (
                    <p className="muted">Selecciona un producto en Busqueda.</p>
                  )}
                  <div className="form-grid">
                    <div>
                      <label className="label">Bodega origen</label>
                      <select
                        className="select"
                        disabled={operacionesDisabled}
                        value={bodegaOrigenId ?? ""}
                        onChange={(e) => setBodegaOrigenId(Number(e.target.value))}
                      >
                        {bodegas.map((b) => (
                          <option key={b.id} value={b.id}>
                            {b.nombre}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="label">Bodega destino</label>
                      <select
                        className="select"
                        disabled={operacionesDisabled}
                        value={bodegaDestinoId ?? ""}
                        onChange={(e) => setBodegaDestinoId(Number(e.target.value))}
                      >
                        {bodegas.map((b) => (
                          <option key={b.id} value={b.id}>
                            {b.nombre}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="label">Cantidad</label>
                      <input
                        className="input"
                        type="number"
                        min={1}
                        disabled={operacionesDisabled}
                        value={cantidadTransfer}
                        onChange={(e) => setCantidadTransfer(e.target.value)}
                      />
                    </div>
                    <div>
                      <label className="label">Observacion (opcional)</label>
                      <input
                        className="input"
                        disabled={operacionesDisabled}
                        value={observacionTransfer}
                        onChange={(e) => setObservacionTransfer(e.target.value)}
                        placeholder="Ej: mover a bodega 2 por pedido"
                      />
                    </div>
                    <button
                      className="btn primary"
                      onClick={transferir}
                      disabled={operacionesDisabled}
                    >
                      Transferir
                    </button>
                  </div>
                </div>
              </div>
            )}

            {activeTab === "movimientos" && (
              <div className="card">
                <div className="card-header">
                  <div>
                    <h3>Movimientos (admin)</h3>
                    <p className="muted">Auditoria de entradas, ventas y transferencias.</p>
                  </div>
                </div>

                <div className="search-row">
                  <input
                    className="input"
                    placeholder="Filtrar por producto..."
                    value={movimientosQuery}
                    onChange={(e) => setMovimientosQuery(e.target.value)}
                  />
                  <button className="btn primary" onClick={cargarMovimientos}>
                    Buscar
                  </button>
                </div>

                <div className="sales-card">
                  {movimientosLoading ? (
                    <p className="muted">Cargando...</p>
                  ) : movimientosRows.length === 0 ? (
                    <p className="muted">No hay movimientos.</p>
                  ) : (
                    <div className="sales-grid">
                      {movimientosRows.map((r, i) => (
                        <div key={i} className="sale-item">
                          <div className="sale-title">
                            <span className="pill">{r.tipo}</span>{" "}
                            <span className="muted">
                              {new Date(r.fecha).toLocaleString()}
                            </span>
                          </div>
                          <div className="sale-meta">
                            Usuario: {r.actor_email ?? "-"} ({r.actor_rol ?? "-"}) | Producto:{" "}
                            {r.producto_nombre ?? "-"} | Cant: {r.cantidad ?? "-"}
                          </div>
                          <div className="sale-meta">
                            Origen: {bodegaNombre(r.bodega_origen_id)} | Destino:{" "}
                            {bodegaNombre(r.bodega_destino_id)}
                          </div>
                          {r.nota && <div className="result-meta">Nota: {r.nota}</div>}
                          {r.payload && (
                            <div className="result-meta">
                              Extra: {JSON.stringify(r.payload)}
                            </div>
                          )}
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </div>
            )}

            {activeTab === "usuarios" && (
              <div className="stack">
                <div className="card">
                  <div className="card-header">
                    <div>
                      <h3>Crear usuario</h3>
                      <p className="muted">Solo administradores.</p>
                    </div>
                  </div>

                  {createUserMsg && (
                    <div
                      className={`msg ${
                        createUserMsg.startsWith("OK") ? "success" : "error"
                      }`}
                    >
                      {createUserMsg}
                    </div>
                  )}

                  <div className="form-grid">
                    <div>
                      <label className="label">Email</label>
                      <input
                        className="input"
                        value={newUserEmail}
                        onChange={(e) => setNewUserEmail(e.target.value)}
                        placeholder="usuario@empresa.com"
                      />
                    </div>
                    <div>
                      <label className="label">Contrasena</label>
                      <input
                        className="input"
                        type="password"
                        value={newUserPassword}
                        onChange={(e) => setNewUserPassword(e.target.value)}
                        placeholder="********"
                      />
                    </div>
                    <div>
                      <label className="label">Rol</label>
                      <select
                        className="select"
                        value={newUserRol}
                        onChange={(e) => setNewUserRol(e.target.value as "admin" | "worker")}
                      >
                        <option value="worker">worker</option>
                        <option value="admin">admin</option>
                      </select>
                    </div>
                    <button
                      className="btn primary"
                      onClick={crearUsuario}
                      disabled={createUserLoading}
                    >
                      {createUserLoading ? "Creando..." : "Crear usuario"}
                    </button>
                  </div>
                </div>

                <div className="card">
                  <div className="card-header">
                    <div>
                      <h3>Usuarios activos</h3>
                      <p className="muted">
                        El dueno puede quitar acceso al asistente desde este panel.
                      </p>
                    </div>
                    <button className="btn ghost" onClick={cargarUsuarios} disabled={usersLoading}>
                      {usersLoading ? "Cargando..." : "Actualizar"}
                    </button>
                  </div>

                  {usersMsg && (
                    <div className={`msg ${usersMsg.startsWith("OK") ? "success" : "error"}`}>
                      {usersMsg}
                    </div>
                  )}

                  <div className="users-list">
                    {usersLoading && managedUsers.length === 0 ? (
                      <p className="muted">Cargando usuarios...</p>
                    ) : managedUsers.length === 0 ? (
                      <p className="muted">No hay usuarios creados.</p>
                    ) : (
                      managedUsers.map((managedUser) => {
                        const isSelf = managedUser.email === userEmail;
                        return (
                          <div key={managedUser.id} className="user-row">
                            <div>
                              <div className="user-row-title">
                                {managedUser.email ?? "Sin email"}
                              </div>
                              <div className="user-row-meta">
                                Rol: {managedUser.rol}
                                {managedUser.created_at
                                  ? ` | Creado: ${new Date(managedUser.created_at).toLocaleString()}`
                                  : ""}
                                {isSelf ? " | Tu cuenta" : ""}
                              </div>
                            </div>
                            <button
                              className="btn danger"
                              onClick={() => eliminarUsuario(managedUser.id)}
                              disabled={deletingUserId === managedUser.id || isSelf}
                            >
                              {deletingUserId === managedUser.id ? "Eliminando..." : "Eliminar"}
                            </button>
                          </div>
                        );
                      })
                    )}
                  </div>
                </div>
              </div>
            )}

            {activeTab === "productos" && (
              <div className="card">
                <div className="card-header">
                  <div>
                    <h3>Crear producto</h3>
                    <p className="muted">Nuevo item en catalogo.</p>
                  </div>
                </div>

                <div className="form-grid">
                  <div>
                    <label className="label">Categoria general</label>
                    <select
                      className="select"
                      value={categoriaId ?? ""}
                      onChange={(e) => setCategoriaId(Number(e.target.value))}
                    >
                      {categorias.map((c) => (
                        <option key={c.id} value={c.id}>
                          {c.nombre}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div>
                    <label className="label">Nombre *</label>
                    <input
                      className="input"
                      value={nombre}
                      onChange={(e) => setNombre(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">SKU (opcional)</label>
                    <input
                      className="input"
                      value={sku}
                      onChange={(e) => setSku(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">Marca</label>
                    <input
                      className="input"
                      value={marca}
                      onChange={(e) => setMarca(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">Modelo</label>
                    <input
                      className="input"
                      value={modelo}
                      onChange={(e) => setModelo(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">Anio</label>
                    <input
                      className="input"
                      value={anio}
                      onChange={(e) => setAnio(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">Descripcion</label>
                    <textarea
                      className="textarea"
                      value={descripcion}
                      onChange={(e) => setDescripcion(e.target.value)}
                    />
                  </div>

                  <div>
                    <label className="label">Foto (obligatoria)</label>
                    <input
                      id="fileInput"
                      className="input"
                      type="file"
                      accept="image/*"
                      onChange={(e) => setFile(e.target.files?.[0] ?? null)}
                    />
                  </div>

                  <button className="btn primary" onClick={crearProducto} disabled={loading}>
                    {loading ? "Guardando..." : "Crear producto"}
                  </button>
                </div>
              </div>
            )}
          </section>
        </div>
      )}
    </div>
  );
}
