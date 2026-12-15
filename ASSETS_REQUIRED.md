# Recursos visuales pendientes de SmartStock AI

Las ilustraciones vectoriales actuales se dibujan dentro de la app. Las rutas de esta tabla son destinos propuestos para futuras fotos autorizadas.

| Recurso y ruta propuesta | Comercio | Pantallas | Tamaño | Composición |
| --- | --- | --- | --- | --- |
| `assets/images/businesses/textile/hero.webp` | Textil | Inicio, Smart Production y Abastecimiento | 960 × 540, 16:9 | Telas, hilos y accesorios de taller sobre una mesa oscura. |
| `assets/images/businesses/technology/hero.webp` | Tecnología | Inicio, Smart Production y Abastecimiento | 960 × 540, 16:9 | Dispositivos y accesorios organizados sobre un mostrador. |
| `assets/images/businesses/hardware/hero.webp` | Ferretería | Inicio, Smart Production y Abastecimiento | 960 × 540, 16:9 | Herramientas y tornillería sobre un banco de trabajo. |
| `assets/images/businesses/food/hero.webp` | Restaurante | Inicio, Smart Production y Abastecimiento | 960 × 540, 16:9 | Ingredientes y utensilios sobre una mesa de preparación. |
| `assets/images/businesses/general/hero.webp` | General | Superficies sin modalidad específica | 960 × 540, 16:9 | Cajas y estanterías de un almacén. |

## Fotos de productos

El inventario ya tiene una columna `image_path`. La ampliación requiere un bucket privado de Supabase Storage con rutas por negocio y producto, políticas por propietario y lectura mediante URL firmada. El flujo debe permitir reutilizar la foto de Smart Vision o seleccionar otra, mostrarla antes de guardar y eliminar el objeto anterior al confirmar el reemplazo. Las ilustraciones decorativas se mantienen separadas de las fotos aportadas por el usuario.
