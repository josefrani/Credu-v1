# Arquitectura funcional — CRedU V1

Este documento convierte las decisiones editoriales aprobadas en una guía de implementación. No crea todavía tablas ni activa servicios externos.

## Entidades y relaciones

- **sources**: medios y canales informativos; nombre, sitio oficial, tipo, estado y datos de contacto públicos.
- **source_channels**: canales de recepción por fuente (RSS/Atom/API/web/redes), URL y método autorizado.
- **source_permissions**: condiciones de uso, alcance, vigencia, evidencia de autorización y restricciones por fuente.
- **source_items**: referencia a cada publicación original detectada; URL canónica, medio, fecha, título de referencia y estado de revisión. Evitar almacenar cuerpos completos de terceros.
- **events**: acontecimiento real que agrupa coberturas relacionadas.
- **event_sources**: relación entre acontecimiento y publicaciones originales, con notas de atribución.
- **news**: publicación editorial propia de CRedU vinculada al acontecimiento; título, resumen, categoría, estado y fechas.
- **news_versions**: versiones inmutables de título y resumen, autor, fecha y motivo del cambio.
- **news_evidence**: afirmaciones o puntos del resumen vinculados a una o más coberturas que los respaldan.
- **media_assets** y **media_permissions**: enlaces/embeds autorizados, procedencia, titularidad, permiso, alcance y vigencia.
- **editorial_reviews**: contradicciones, baja confianza, dudas legales y decisiones de revisión.
- **admin_users** y **publication_logs**: identidad/roles del equipo y auditoría de acciones.
- **processing_jobs**: tareas de importación y procesamiento futuras, con estado y errores.
- **social_posts**: registro de difusión en redes cuando se implemente.

## Reglas editoriales obligatorias

1. Varias coberturas del mismo acontecimiento alimentan una sola noticia CRedU.
2. Una nueva cobertura se incorpora al acontecimiento existente si corresponde; no duplicar noticias.
3. Cada modificación publicada genera una nueva versión; nunca sobrescribir el historial.
4. Mostrar fecha/hora de actualización y una explicación breve del dato nuevo.
5. Las diferencias entre fuentes se atribuyen explícitamente. Contradicciones materiales o incertidumbre bloquean la publicación automática y requieren revisión.
6. Cada noticia publicada debe tener al menos una fuente enlazada y crédito visible.
7. Los resúmenes son originales, breves y redactados por CRedU. No reproducir artículos ni fragmentos extensos.
8. No reutilizar imágenes, audio o video de terceros sin permiso; priorizar enlaces y reproductores oficiales autorizados.
9. No asumir que RSS, acceso público o atribución equivalen a una licencia de reutilización.
10. Retirar una noticia no elimina su historial ni sus registros de auditoría.

## Estados sugeridos

- Cobertura: detectada, pendiente de revisión, validada, descartada.
- Acontecimiento: en seguimiento, cerrado.
- Noticia: borrador, revisión, publicada, retirada.
- Revisión: abierta, resuelta, descartada.
- Permiso: pendiente, autorizado, restringido, vencido, denegado.

## Seguridad y costos

- Separar el sitio público del panel privado.
- Autenticación y autorización por roles; no confiar en datos de perfil editables por el usuario para conceder permisos.
- Activar políticas de acceso por fila (RLS) en todas las tablas expuestas.
- Claves privilegiadas solo en servidor/entorno secreto, nunca en el navegador ni en Git.
- No desplegar backend, base de datos ni tareas automáticas hasta elegir y verificar sus límites gratuitos vigentes.
- No contratar planes ni habilitar cargos automáticos.

## Etapas de construcción

1. Portal estático y componentes visuales (base actual).
2. Esquema SQL versionado y políticas de seguridad, tras seleccionar infraestructura.
3. Panel privado y operaciones editoriales manuales.
4. Publicación de noticias, fuentes, versiones y enlaces.
5. Multimedia autorizada.
6. Automatización gradual con revisión humana y fuentes permitidas.
7. Difusión social, inicialmente manual.

La arquitectura no constituye una opinión legal ni garantiza por sí sola cumplimiento normativo. Antes del lanzamiento, revisar el modelo con asesoría argentina en propiedad intelectual y los términos de cada medio.