# SmartStock AI

**Integrante:** Josue Patino

## Descripción

SmartStock AI es una aplicación Flutter para pequeños comercios que necesitan consultar existencias, registrar compras y ventas y saber qué productos reponer. Una foto puede sugerir el nombre, la categoría y la unidad de un producto. La persona revisa y corrige la sugerencia antes de guardarla.

## Funciones de la versión mínima

- Registro por correo, inicio y cierre de sesión. Cada cuenta puede configurar un negocio de tecnología, restaurante, textil o ferretería, con categorías iniciales según la modalidad.
- Registro de productos, compras y ventas. PostgreSQL calcula el costo promedio, rechaza ventas sin stock suficiente y conserva el historial. La app muestra hasta 50 movimientos recientes por producto.
- Reconocimiento de productos a partir de una foto con Gemini o Groq. Si falla el análisis, el formulario manual sigue disponible.
- Ideas de producción con Gemini a partir del inventario. El cálculo estima cuántas piezas puedes fabricar y qué falta para la cantidad elegida. Puedes corregir el consumo por pieza.
- Resumen con el valor del inventario, alertas de existencias, ingresos y ganancia bruta del día según la hora de Ecuador continental.
- Lista de reposición y búsqueda de proveedores por producto y ciudad. En **Mis proveedores** puedes guardar un nombre y pulsar **Usar mi ubicación actual** para registrar el punto GPS en el que estás. También puedes escribir una dirección. Toca un proveedor guardado para abrirlo en Google Maps.

## Capturas por tipo de negocio

Las capturas se tomaron en la interfaz de Flutter con datos de ejemplo. Muestran cómo se adapta el catálogo al tipo de negocio elegido durante la configuración.

| Tienda de telas · Textil | Panadería · Restaurante |
| --- | --- |
| <img src="docs/evidencias/inventario-textil.png" width="235" alt="Catálogo textil con lino natural en metros"> | <img src="docs/evidencias/inventario-panaderia.png" width="235" alt="Catálogo de panadería con harina de trigo en kilogramos"> |

| Ferretería | Comercio · Tecnología |
| --- | --- |
| <img src="docs/evidencias/inventario-ferreteria.png" width="235" alt="Catálogo de ferretería con un martillo de carpintero"> | <img src="docs/evidencias/inventario-comercial.png" width="235" alt="Catálogo de un comercio de tecnología con cables USB-C"> |

[Ver las cinco pantallas principales de la app](docs/evidencias/fase2-pantallas-prueba.png)

## Arquitectura y decisiones

Flutter contiene las pantallas y los formularios. Provider administra la sesión y la configuración del negocio. Los servicios Dart llaman a Supabase Auth, a PostgreSQL y a la función Edge de reconocimiento.

| Decisión | Motivo |
| --- | --- |
| Calcular el stock y el costo promedio en PostgreSQL | Una transacción actualiza el inventario y el historial. Los permisos impiden que el cliente escriba directamente sobre el stock. |
| Llamar al servicio de IA desde una función Edge | La clave privada queda en Supabase. La función verifica la cuenta, aplica una cuota de 20 solicitudes diarias por negocio y devuelve sugerencias editables. |
| Abrir Google Maps mediante enlaces | La búsqueda usa el producto y la ciudad que escribe la persona. La ubicación se solicita al pulsar el botón y sirve para abrir el punto en el mapa. |

## Configuración y ejecución

Se usó Flutter **3.50.3** y Dart **3.14.3**. Desde la raíz del repositorio:

1. Aplica los archivos de [`supabase/migrations`](supabase/migrations/) en orden de nombre a un proyecto Supabase.
2. Guarda `GEMINI_API_KEY` en **Supabase → Edge Functions → Secrets** y despliega `identify-product` y `plan-production`. Ambas usan `gemini-3.5-flash-lite` de forma predeterminada. El escáner también admite Groq si solo está configurada `GROQ_API_KEY`.
3. Instala las dependencias y ejecuta la app con la URL y la clave **Publishable** de tu proyecto.

```powershell
flutter pub get
flutter run -d chrome `
  --dart-define="SUPABASE_URL=https://TU_PROYECTO.supabase.co" `
  --dart-define="SUPABASE_PUBLISHABLE_KEY=TU_CLAVE_PUBLICABLE"
```

Para generar la APK:

```powershell
flutter build apk --release `
  --dart-define="SUPABASE_URL=https://TU_PROYECTO.supabase.co" `
  --dart-define="SUPABASE_PUBLISHABLE_KEY=TU_CLAVE_PUBLICABLE"
```

Flutter guarda el instalador en `build/app/outputs/flutter-apk/app-release.apk`. Es compatible con Android 7.0 o superior y usa la firma de pruebas para instalación directa.

## Validación

En la compilación del rediseño, `flutter analyze` terminó sin hallazgos y pasaron las 16 pruebas de Flutter. Para repetir la verificación, ejecuta `flutter analyze` y `flutter test`.

El 14 de diciembre de 2026 se instaló la APK de entrega en el emulador Android y se confirmó que abre el formulario de inicio de sesión. [Captura de la app instalada](docs/evidencias/inicio-android.png)

| Prueba | Resultado observado |
| --- | --- |
| Registro de negocio tras autenticarse | El autor confirmó el flujo en Chrome con su proyecto Supabase. |
| Compra y costo promedio | En PostgreSQL local, 10 unidades a $100 y una compra de 5 a $130 dieron 15 unidades a $110. |
| Venta e historial | En PostgreSQL local, vender 5 unidades a $150 dejó 10 y registró el costo de $110 por unidad. El autor confirmó el recorrido de inventario en Chrome. |
| Venta por encima del stock | PostgreSQL rechazó vender 11 con 10 disponibles. En la prueba de interfaz se pudo corregir la cantidad y reintentar. |
| Falla de ubicación | La prueba de interfaz permitió buscar por ciudad y confirmó que el enlace de Google Maps contenía el producto y la ciudad. |
| Navegación móvil | La prueba de interfaz recorrió Inicio, Inventario, IA, Abasto y Mi negocio a 360 px y comprobó que el catálogo conserva la búsqueda al cambiar de pestaña. |

El autor confirmó en un Infinix Hot 30 el recorrido de foto real, sugerencia de Gemini, edición y guardado del producto. También confirmó que pudo guardar la ubicación de un proveedor. La prueba local comprobó que el punto guardado se puede abrir en Maps.

## Entrega

| Entregable | Archivo o enlace |
| --- | --- |
| Código fuente y documentación | Este repositorio |
| Instalador para Android 7.0 o superior | `app-release.apk` · Pendiente de agregar el enlace de OneDrive |
| Video de demostración | `SmartStock-AI-demostracion.mp4` · Pendiente de agregar el enlace de OneDrive |

Sube el APK y el video a OneDrive. Crea un enlace de solo lectura para cada archivo con acceso para quien evalúe la entrega y sustituye los textos pendientes de la tabla por esos enlaces. Comprueba que se puedan abrir desde otra cuenta o una ventana privada, según el permiso configurado.

En el video puedes mostrar cómo reconocer un producto desde una foto, revisar la sugerencia y guardarla, registrar una compra o venta, analizar qué puedes fabricar con el inventario y guardar la ubicación de un proveedor.

## Alcance pendiente

El formulario registra los datos básicos del producto. Quedan pendientes los campos específicos por modalidad, guardar la foto como adjunto privado, conservar recetas y registrar la fabricación como movimiento de inventario. Las ideas de producción actuales son estimaciones y dejan el stock intacto.
