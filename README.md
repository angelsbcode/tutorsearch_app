# TutorUP

Aplicación Flutter conectada con Firebase Authentication, Cloud Firestore y
Firebase Storage. Después de la guía de bienvenida, el acceso principal es el
inicio de sesión; desde ahí se puede abrir el registro si todavía no existe
una cuenta.

En la primera ejecución se muestra la guía de bienvenida antes del acceso.
**Omitir** y **Comenzar** llevan al inicio de sesión y guardan la preferencia en
el dispositivo; en las siguientes aperturas se puede ir directamente al acceso.
Una sesión ya iniciada entra directamente a su pantalla principal.

## Desarrollo local

```powershell
flutter pub get
flutter run
```

La configuración FlutterFire del proyecto apunta a `tutorsearchapp-b7d46`.

## Perfiles

Cada perfil se guarda en `user/{uid}`. El nombre se sincroniza con Firebase
Authentication y Firestore; las fotos se guardan en
`profile_photos/{uid}/...` y se limitan a 5 MB.
Para compatibilidad, un perfil antiguo sin `estado` se considera activo; si
el perfil tiene un estado explícito distinto de `activo`, ese bloqueo se
mantiene.

## Panel administrativo

El panel no acepta el campo `rol` de Firestore como prueba de administración.
Requiere el custom claim `admin: true`, asignado por un propietario del proyecto
con Firebase Admin SDK. Para asignar el claim a una cuenta existente:

```powershell
npm --prefix functions ci
gcloud auth application-default login
npm --prefix functions run grant-admin -- admin@upmh.edu.mx
```

El administrador debe cerrar sesión y volver a iniciarla para actualizar su
token. El panel permite crear cuentas, cambiar el tipo de cuenta, enviar un
correo para definir/restablecer contraseña, registrar reportes y eliminar
permanentemente cuentas. La eliminación también borra el perfil, las fotos,
las materias publicadas y las solicitudes de tutoría; no puede deshacerse.

## Materias, disponibilidad y tutorías

Los tutores pueden publicar una oferta por materia con descripción, modalidad,
precio por hora y días/horario semanal. La disponibilidad se configura por
materia. Los alumnos buscan ofertas activas y solicitan una hora disponible;
la solicitud queda pendiente hasta que el tutor la acepte o rechace. El tutor
también puede proponer otro horario. El alumno ve la solicitud en **Mis
tutorías** y puede aceptar o rechazar el cambio, o cancelar la tutoría. Las
solicitudes se guardan en Firestore y las acciones de agenda se validan en
Cloud Functions para evitar reservar un horario ocupado.

El precio mostrado es informativo; la app todavía no procesa pagos.

En la búsqueda, el alumno puede agregar varias sesiones de una hora al carrito,
elegir un horario para cada una y revisar el total estimado. Al enviar, se crea
una solicitud independiente por sesión; el carrito no cobra ni persiste al
cerrar la app. El envío requiere las Cloud Functions desplegadas.

Al terminar una tutoría confirmada, el alumno puede dejar una calificación de
1 a 5 y un comentario opcional. Las reseñas son anónimas y solo se aceptan una
vez por solicitud; Cloud Functions valida la cuenta participante y el horario
finalizado. Las colecciones `tutorReviews` y `tutorRatings` son de solo lectura
desde la app y se actualizan únicamente desde la función confiable.

Firestore crea las colecciones al guardar el primer documento. La app usa
`user/{uid}` para perfiles, `tutorOfferings/{offeringId}` para materias
publicadas, `tutoringRequests/{requestId}` para solicitudes y
`userReports/{reportId}` para reportes administrativos. Las solicitudes se
crean y actualizan únicamente mediante Cloud Functions; las reglas limitan las
lecturas al alumno y tutor participantes. Los documentos públicos de reseñas
no guardan el UID, correo ni nombre del alumno. `demoTutorOfferings/{offeringId}`
contiene perfiles de muestra sin cuenta, correo ni posibilidad de agendar; solo
los usuarios autenticados pueden leerlos y las escrituras desde la app están
bloqueadas.

Para cargar o actualizar de forma idempotente los tres perfiles de muestra,
autentícate con Google Application Default Credentials y ejecuta:

```powershell
gcloud auth application-default login
npm --prefix functions run seed-demo-tutors -- --apply
```

El comando usa Firebase Admin SDK y apunta a `tutorsearchapp-b7d46` por defecto;
`GCLOUD_PROJECT` permite seleccionar otro proyecto. No crea cuentas ni correos.
Los perfiles aparecen en la búsqueda con la etiqueta **Demostración** y no se
pueden agendar. Despliega primero las reglas de Firestore para permitir su
lectura.

## Desplegar las reglas y funciones

Habilita Email/Password en Firebase Authentication y configura Cloud Firestore
y Firebase Storage en el proyecto. El despliegue incluye las funciones para
crear/gestionar solicitudes y reseñas, las reglas de las nuevas colecciones y
las reglas de Storage:

```powershell
npm --prefix functions ci
npm --prefix functions run build
firebase deploy --project tutorsearchapp-b7d46 --only functions,firestore:rules,storage
```

Las reglas de Firestore y Storage de este repositorio se aplican al desplegarlas;
revisa cualquier regla existente en Firebase Console antes de reemplazarla.
Si la app muestra `permission-denied`, verifica que estas reglas y las
Cloud Functions ya estén desplegadas en el mismo proyecto configurado en
`firebase_options.dart`. No es necesario crear las colecciones manualmente.
Cloud Functions requiere el plan Blaze. Antes de desplegar las reglas de
Storage, crea el bucket desde Firebase Console (**Storage > Get started**).
No se despliega nada automáticamente desde la app.
