# Dale la Vuelta

Aplicación móvil desarrollada con Flutter y Dart para publicar, buscar, vender, intercambiar o donar productos que todavía pueden aprovecharse. El proyecto busca conectar a personas de Dolores Hidalgo y otros municipios de Guanajuato, fomentar el consumo responsable y reducir la generación de residuos.

## Propósito

Dale la Vuelta ofrece un espacio organizado para dar una segunda oportunidad a objetos usados. Las personas usuarias pueden consultar información detallada, fotografías y ubicación de los productos, comunicarse con la persona vendedora y administrar sus propias publicaciones.

## Funciones principales

### Registro, acceso y sesión

- Registro de usuarios y organizaciones.
- Inicio y cierre de sesión.
- Contraseñas protegidas mediante hash.
- Recuperación automática de la sesión guardada.
- Acceso a pantallas según el rol de la cuenta.
- El registro público no permite crear cuentas de administrador.

### Publicaciones

- Creación de publicaciones para venta, intercambio o donación.
- Selección de categoría y estado del producto.
- Captura de título, descripción, precio, características y ubicación.
- Incorporación de fotografías desde la cámara o galería.
- Consulta de todos los datos y galería de imágenes del producto.
- Edición de publicaciones propias.
- Estados administrados por el propietario: activa, pausada, desactivada y vendida.
- Opción de indicar comprobante de propiedad en categorías seleccionadas; se comparte de forma privada mediante el chat y no es validado por la aplicación.

### Inicio, búsqueda y ubicación

- Visualización de publicaciones reales almacenadas en SQLite.
- Búsqueda por texto.
- Filtros por categoría, modalidad, estado, municipio y rango de precio.
- Selección de ubicación mediante mapa y geolocalización.

### Favoritos, compras y reputación

- Guardado y eliminación de productos favoritos mediante una hoja.
- Apartado de favoritos en el perfil.
- Selección del comprador al marcar una publicación como vendida.
- Historial de compras del usuario seleccionado.
- Calificación de una compra de 1 a 5 hojitas.
- Cada hojita recibida suma un eco-punto a la persona vendedora.
- Consulta de la reputación y eco-puntos acumulados.

### Chats

- Creación o recuperación de conversaciones asociadas a una publicación.
- Mensajes entre la persona interesada y la persona propietaria del producto.
- Lista de conversaciones con último mensaje y mensajes pendientes.
- Acceso al chat desde el detalle del producto.

### Administración

- Resumen general de usuarios, publicaciones y categorías.
- Consulta, búsqueda, activación y desactivación de usuarios.
- Consulta y eliminación de publicaciones.
- Creación, activación y desactivación de categorías.
- Creación controlada de otras cuentas de administrador.
- Sesión administrativa persistente y cierre de sesión.

## Roles disponibles

| Rol | Funciones principales |
| --- | --- |
| Usuario | Publicar productos, buscar, usar favoritos y chats, administrar publicaciones, consultar compras y calificar con hojitas. |
| Organización | Acceder a las funciones de reutilización y donación desde un panel adaptado a organizaciones. |
| Administrador | Gestionar usuarios, publicaciones, categorías y cuentas administrativas. |

## Tecnologías utilizadas

- **Flutter y Dart:** desarrollo de la interfaz y lógica de la aplicación.
- **SQLite (`sqflite`):** persistencia local de usuarios, sesiones, publicaciones, imágenes, favoritos, conversaciones, compras y calificaciones.
- **Cryptography:** protección de contraseñas.
- **Image Picker y Path Provider:** selección y almacenamiento local de fotografías.
- **Flutter Map y LatLong2:** visualización y selección de ubicaciones.
- **Geolocator y Geocoding:** obtención y conversión de ubicación.
- **Google Fonts:** tipografía de la interfaz.

## Manejo de estado y persistencia

La aplicación utiliza `StatefulWidget` y `setState()` para actualizar la interfaz después de búsquedas, filtros, formularios y operaciones sobre la base de datos. `IndexedStack` conserva el estado de las secciones principales mientras se navega entre Inicio, Buscar, Chats y Perfil.

La clase `Sesion` mantiene en memoria los datos de la cuenta activa y la tabla `sesion` permite recuperar el acceso al volver a abrir la aplicación. La información funcional se guarda en una base de datos SQLite mediante servicios especializados.

> **Alcance actual:** Para sincronización en tiempo real entre teléfonos, notificaciones remotas y respaldo en la nube integramos  una API y una base de datos centralizada.

## Estructura del proyecto

```text
lib/
├── database/     # Creación, migraciones y acceso a SQLite
├── models/       # Sesión, usuario y publicación
├── screens/      # Pantallas y flujos de la aplicación
├── services/     # Usuarios, publicaciones, imágenes, chats, favoritos y calificaciones
├── widgets/      # Componentes visuales reutilizables
└── main.dart     # Punto de entrada
```

## Requisitos

- Flutter compatible con Dart `^3.13.2`.
- Android Studio o Visual Studio Code con las extensiones de Flutter y Dart.
- Android SDK y un emulador, o un dispositivo Android con depuración USB habilitada.
- Git para descargar el apk.
- Conexión a internet para descargar las dependencias durante la instalación.

## Instalación y ejecución

1. Clona el repositorio:

   ```bash
   git clone https://github.com/BadKitty-png/daleotravuelta.git
   ```

2. Entra a la carpeta del proyecto:

   ```bash
   cd daleotravuelta
   ```

3. Instala las dependencias:

   ```bash
   flutter pub get
   ```

4. Verifica la instalación de Flutter:

   ```bash
   flutter doctor
   ```

5. Conecta un teléfono o inicia un emulador y comprueba que sea reconocido:

   ```bash
   flutter devices
   ```

6. Ejecuta la aplicación seleccionando el identificador mostrado por el comando anterior:

   ```bash
   flutter run -d ID_DEL_DISPOSITIVO
   ```

## Uso básico

1. Registra una cuenta de usuario u organización.
2. Inicia sesión y explora las publicaciones disponibles.
3. Usa Buscar para aplicar texto, categorías y filtros.
4. Abre un producto para consultar sus datos, fotografías y reputación del vendedor.
5. Guarda el producto como favorito o contacta a su propietario mediante el chat.
6. Para publicar, selecciona modalidad y categoría, agrega los datos y fotografías, define el precio y confirma la ubicación.
7. Desde Perfil puedes editar o cambiar el estado de tus publicaciones, consultar favoritos y revisar tus compras.
8. Cuando una publicación se marca como vendida y se asigna un comprador, este puede calificar la operación con hojitas.

## Capturas de pantalla

Las capturas siguientes fueron obtenidas de la versión funcional ejecutada en un dispositivo Android.

### Inicio, panel y búsqueda

| Inicio | Panel del usuario |
| --- | --- |
| ![Inicio con publicaciones reales](screenshots/01-Inicio.png) | ![Panel del usuario con eco-puntos](screenshots/02-Panel-usuario.png) |

| Búsqueda por categoría | Filtros avanzados |
| --- | --- |
| ![Búsqueda de publicaciones](screenshots/03-Busqueda.png) | ![Filtros de publicaciones](screenshots/04-Filtros.png) |

### Actividad de la cuenta

| Conversaciones | Perfil y eco-puntos |
| --- | --- |
| ![Conversaciones asociadas a publicaciones](screenshots/15-Chats.png) | ![Perfil del usuario y resumen de actividad](screenshots/16-Perfil.png) |

| Productos favoritos | Compras y calificaciones |
| --- | --- |
| ![Productos guardados como favoritos](screenshots/05-Favoritos.png) | ![Compras calificadas con hojitas](screenshots/06-Mis-compras.png) |

![Administración de publicaciones propias](screenshots/07-Mis-publicaciones.png)

### Producto y reputación

| Detalle del producto | Reputación y eco-puntos |
| --- | --- |
| ![Detalle de una publicación](screenshots/08-Detalle-producto.png) | ![Reputación del vendedor y eco-puntos](screenshots/09-Reputacion-ecopuntos.png) |

### Flujo de publicación

| Modalidad y categoría | Datos y fotografías |
| --- | --- |
| ![Selección del tipo de publicación](screenshots/10-Publicar-tipo.png) | ![Formulario con fotografías del producto](screenshots/11-Publicar-datos-fotos.png) |

### Administración

| Resumen administrativo | Gestión de usuarios |
| --- | --- |
| ![Resumen del panel administrativo](screenshots/12-Admin-resumen.png) | ![Gestión de usuarios desde administración](screenshots/13-Admin-usuarios.png) |

| Gestión de publicaciones | Gestión de categorías |
| --- | --- |
| ![Gestión de publicaciones desde administración](screenshots/17-Admin-publicaciones.png) | ![Gestión de categorías desde administración](screenshots/18-Admin-categorias.png) |

### Evidencia del equipo

![Equipo de desarrollo](screenshots/14-Foto-equipo.jpeg)

## Organización y colaboración

El código está organizado por responsabilidades en modelos, pantallas, servicios, widgets y acceso a datos. El historial del repositorio conserva commits de las cuentas participantes y permite identificar sus aportaciones al proyecto.

### Integrantes

- Jan Carlo Martínez Martínez — cuenta de GitHub `BadKitty-png`.
- Lluvia Estefanía Villanueva Lazo — cuenta de GitHub `Lluvia-18`.
- Katya Valentina Grifaldo Martinez.

### Evidencia de contribuciones

Para consultar las aportaciones de todos los integrantes:

1. Abre la pestaña **Insights** del repositorio en GitHub.
2. Selecciona **Contributors** para consultar la actividad por cuenta.
3. Abre **Commits** para revisar los cambios y mensajes registrados.

También puedes consultar el historial local con:

```bash
git log --oneline --all
git shortlog -sne --all
```

## Estado del proyecto

El prototipo funcional incluye autenticación, persistencia local, publicaciones con fotografías y ubicación, búsqueda, filtros, favoritos, chats, administración, gestión de compras, calificaciones y eco-puntos.

Mejoras previstas:

- Seguimiento opcional de entregas.
- Pruebas automatizadas adicionales.

## Demostración académica

- **Dispositivo:** teléfono Android.
- **Fecha:** 27 de octubre de 2026.
- **Modalidad:** presencial.

## Créditos

Proyecto desarrollado por el equipo **ReCode** para la asignatura **Desarrollo de Aplicaciones Móviles**, con la orientación y revisión del profesor **Anastacio Rodríguez García**.
