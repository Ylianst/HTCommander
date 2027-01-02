// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'Servidor rtl_tcp';

  @override
  String get sdrPort => 'Puerto TCP';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp no usa autenticación ni cifrado. Usa localhost o una red local de confianza.';

  @override
  String sdrConnectionError(String details) {
    return 'Error de conexión SDR: $details';
  }

  @override
  String get sdrZoomIn => 'Acercar';

  @override
  String get sdrZoomOut => 'Alejar';

  @override
  String get sdrReconnectOnStartup => 'Reconectar al iniciar';

  @override
  String get sdrInvalidValue => 'Introduce un valor válido.';

  @override
  String get sdrSettings => 'Configuración de SDR';

  @override
  String get sdrVfoTracking => 'Seguir la frecuencia central del SDR';

  @override
  String get sdrShowChannel => 'Mostrar en SDR';

  @override
  String get sdrFrequencyCorrection => 'Corrección (PPM)';

  @override
  String get sdrManualGain => 'Ganancia manual del sintonizador';

  @override
  String get sdrGain => 'Ganancia (dB)';

  @override
  String get sdrDigitalAgc => 'AGC digital';

  @override
  String get sdrApply => 'Aplicar';

  @override
  String get sdrWaitingForIq => 'Esperando muestras IQ...';

  @override
  String get sdrSetVfoA => 'Establecer VFO A';

  @override
  String get sdrSetVfoB => 'Establecer VFO B';

  @override
  String get sdrWaterfallHint =>
      'Conecta un dongle RTL-SDR o un servidor rtl_tcp para iniciar el espectrograma.';

  @override
  String get sdrSourceUsb => 'Dongle USB';

  @override
  String get sdrSourceNetwork => 'Servidor rtl_tcp';

  @override
  String get sdrUsbDevice => 'Dongle';

  @override
  String get sdrUsbRefresh => 'Actualizar';

  @override
  String get sdrUsbNoDevices =>
      'No se encontr? ning?n dongle RTL-SDR. Con?ctalo y selecciona Actualizar.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows necesita el controlador WinUSB para este dongle. Ejecuta Zadig una vez, selecciona \"Bulk-In, Interface (Interface 0)\", elige WinUSB y selecciona Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'Descargar Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      'Sin permiso para abrir el dongle. Instala el paquete deb o rpm de HTCommander (o a?ade una regla udev para el ID USB 0bda:2838) y vuelve a conectar el dongle.';

  @override
  String get sdrUsbBusy => 'Otra aplicaci?n est? usando el dongle.';

  @override
  String get sdrUsbDisconnected => 'El dongle se desconect?.';

  @override
  String get sdrOpenInSeparateWindow =>
      'El SDR est? abierto en una ventana independiente.';

  @override
  String get sdrFmChannels => 'Canales FM';

  @override
  String get sdrFmNoChannels => 'No hay canales FM guardados.';

  @override
  String get sdrFmAdd => 'Añadir canal FM';

  @override
  String get sdrFmEdit => 'Editar canal FM';

  @override
  String get sdrFmSave => 'Guardar';

  @override
  String get sdrFmSaveError => 'No se pudieron guardar los canales FM.';

  @override
  String get sdrFmEnabled => 'Activar canal';

  @override
  String get sdrFmMonitor => 'Escuchar voz';

  @override
  String get sdrFmStopMonitor => 'Dejar de escuchar la voz';

  @override
  String get sdrFmNameRequired => 'Introduce un nombre de canal.';

  @override
  String get sdrFmReservedName =>
      'APRS está reservado y no se puede usar como nombre de canal de Comms.';

  @override
  String get sdrFmUsage => 'Uso';

  @override
  String get sdrFmNarrow => 'FM estrecha';

  @override
  String get sdrFmWide => 'FM ancha';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Fuera del rango de captura';

  @override
  String get sdrFmCapacity => 'Límite de canales activos alcanzado';

  @override
  String get sdrFmSquelched => 'Silenciado por el squelch';

  @override
  String get sdrFmListening => 'En escucha';

  @override
  String get meshBlocked => 'Bloqueados';

  @override
  String get meshBlockStation => 'Bloquear estación';

  @override
  String get meshUnblockStation => 'Desbloquear estación';

  @override
  String get meshNoBlockedStations => 'No hay estaciones bloqueadas';

  @override
  String get meshUserShort => 'Usuario';

  @override
  String get meshReply => 'Responder';

  @override
  String get meshReact => 'Reaccionar';

  @override
  String get meshReplyConversationChanged =>
      'El chat ha cambiado. Abre el menú del mensaje en el chat actual para responder.';

  @override
  String get meshHideChat => 'Ocultar chat';

  @override
  String get meshHideChatPrompt =>
      '¿Ocultar este chat de la lista? Se conservan el contacto y el historial de mensajes. Los nuevos mensajes recibidos lo mostrarán de nuevo.';

  @override
  String get meshRetries => 'Reintentos';

  @override
  String get meshHeardRepeats => 'Repeticiones recibidas';

  @override
  String get meshInvalidValue => 'Introduzca un valor válido.';

  @override
  String get meshRadioTools => 'Herramientas de radio';

  @override
  String get meshRouting => 'Enrutamiento';

  @override
  String get meshAutoRoute => 'Automático (ruta aprendida y luego inundación)';

  @override
  String get meshFloodRoute => 'Inundación';

  @override
  String get meshDirectRoute => 'Directo (cero saltos)';

  @override
  String get meshManualRoute => 'Ruta manual';

  @override
  String get meshPathHex => 'Hashes de saltos (hex)';

  @override
  String get meshHashWidth => 'Bytes por salto';

  @override
  String get meshRouteHistory => 'Rutas recientes';

  @override
  String get meshStats => 'Estadísticas';

  @override
  String get meshTelemetry => 'Telemetría';

  @override
  String get meshPackets => 'Paquetes';

  @override
  String get meshPacketCapture => 'Capturar paquetes recibidos';

  @override
  String get meshPacketCaptureHelp =>
      'Conserva hasta 100 paquetes recibidos mientras este diálogo está abierto. Los datos pueden incluir nombres o ubicaciones. No se guardan en disco ni se descifran.';

  @override
  String get meshRadioChangeWarning =>
      'Los cambios se aplican inmediatamente y pueden desconectar a otros nodos. Use frecuencias y potencia permitidas en su región. Si falla un comando, los cambios anteriores pueden haberse aplicado; actualice antes de reintentarlo.';

  @override
  String get meshRadioReboot => 'Reiniciar radio';

  @override
  String get meshSyncClock => 'Sincronizar reloj';

  @override
  String get meshAllowNone => 'Nadie';

  @override
  String get meshAllowContacts => 'Permisos por contacto';

  @override
  String get meshAllowAll => 'Todos';

  @override
  String get meshLocationAdvert => 'Incluir ubicación en anuncios';

  @override
  String get meshAutoAdd => 'Añadir automáticamente nodos descubiertos';

  @override
  String get meshOverwrite => 'Sobrescribir el más antiguo al llenarse';

  @override
  String get meshPathToolsHelp =>
      'Automático conserva las rutas aprendidas y el último intento por inundación. Las opciones explícitas se aplican a cada reintento. Las rutas manuales usan hashes completos de 1–3 bytes por salto; los prefijos ambiguos no verifican identidades.';

  @override
  String get meshNoiseFloor => 'Nivel de ruido (dBm)';

  @override
  String get meshTxAirtime => 'Tiempo de transmisión (s)';

  @override
  String get meshRxAirtime => 'Tiempo de recepción (s)';

  @override
  String get meshUptime => 'Tiempo de actividad (s)';

  @override
  String get meshBase => 'Básica';

  @override
  String get meshEnvironment => 'Entorno';

  @override
  String get meshStorage => 'Almacenamiento';

  @override
  String get meshManage => 'Contactos y canales';

  @override
  String get meshDiscovery => 'Descubrimiento';

  @override
  String get meshScanNearby => 'Buscar cerca';

  @override
  String get meshSavedContacts => 'Contactos de la radio';

  @override
  String get meshSaveToRadio => 'Guardar en la radio';

  @override
  String get meshCopyLink => 'Copiar enlace';

  @override
  String get meshShowChannelQr => 'Mostrar código QR';

  @override
  String get meshChannelActions => 'Acciones del canal';

  @override
  String get meshContactActions => 'Acciones del contacto';

  @override
  String get meshChannelQrWarning =>
      'Cualquiera que tenga este código puede leer y enviar mensajes en el canal.';

  @override
  String get meshBroadcastContact => 'Difundir contacto';

  @override
  String get meshImportLink => 'Importar enlace';

  @override
  String get meshLink => 'Enlace MeshCore';

  @override
  String get meshHistorySearch => 'Buscar en el historial';

  @override
  String get meshLoadOlder => 'Cargar anteriores';

  @override
  String get meshSearchHint => 'Buscar texto del mensaje o remitente';

  @override
  String get meshNoResults => 'No hay mensajes coincidentes';

  @override
  String get meshWrongRadio => 'Este mensaje pertenece a otra radio compañera.';

  @override
  String get meshRemoveRadioContactPrompt =>
      '¿Eliminar este contacto de la radio actual? Se conservan la libreta de direcciones compartida y el historial de mensajes. Esta radio no volverá a añadir el contacto automáticamente.';

  @override
  String meshUnreadCount(int count) {
    return '$count sin leer';
  }

  @override
  String get sstvReportTitle => 'Informe de señal SSTV';

  @override
  String get sstvReportCompletion => 'Líneas decodificadas';

  @override
  String get sstvReportComplete => 'Completo';

  @override
  String get sstvReportPartial => 'Parcial';

  @override
  String get sstvReportAudioDuration => 'Audio medido';

  @override
  String get sstvReportSampleRate => 'Frecuencia de muestreo';

  @override
  String get sstvReportRms => 'Nivel RMS de audio';

  @override
  String get sstvReportPeak => 'Nivel máximo de audio';

  @override
  String get sstvReportClipping => 'Muestras a escala completa';

  @override
  String get sstvReportSyncCount => 'Pulsos de sincronización aceptados';

  @override
  String get sstvReportOffset =>
      'Desviación media de frecuencia de sincronización';

  @override
  String get sstvReportTiming => 'Error RMS de temporización de sincronización';

  @override
  String get sstvReportSilence => 'Silencio (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Recibir boletines y anuncios';

  @override
  String get aprsAllBulletins => 'Todos los boletines';

  @override
  String get aprsBulletins => 'Boletines';

  @override
  String get aprsBulletinCleared => 'Boletín borrado';

  @override
  String get aprsBulletinReadOnly => 'Avisos de difusión - solo lectura';

  @override
  String get aprsPostBulletinMenu => 'Publicar boletín...';

  @override
  String get aprsPostBulletinTitle => 'Publicar boletín APRS';

  @override
  String get aprsPostBulletin => 'Publicar';

  @override
  String get aprsBulletinType => 'Tipo';

  @override
  String get aprsBulletinTypeGeneral => 'Boletín general';

  @override
  String get aprsBulletinTypeGroup => 'Boletín de grupo';

  @override
  String get aprsBulletinTypeAnnouncement => 'Anuncio';

  @override
  String get aprsBulletinLine => 'Línea';

  @override
  String get aprsBulletinGroup => 'Grupo';

  @override
  String get aprsBulletinText => 'Texto';

  @override
  String get aprsClearBulletinMenu => 'Borrar boletín...';

  @override
  String get aprsClearBulletinTitle => 'Borrar boletín APRS';

  @override
  String get aprsClearBulletinHelp =>
      'Envía un boletín vacío para borrar la línea seleccionada en las estaciones receptoras.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 bytes';
  }

  @override
  String get aprsBulletinSendVia => 'Enviar por';

  @override
  String aprsBulletinAddress(String address) {
    return 'Enviado a $address desde su indicativo';
  }

  @override
  String get aprsBulletinHelp =>
      'Los boletines se transmiten una vez y no se confirman. Publicar de nuevo la misma línea la reemplaza.';

  @override
  String get aprsBulletinTooLong =>
      'El texto del boletín no puede superar los 67 bytes.';

  @override
  String get otaSendBeacon => 'Enviar baliza';

  @override
  String get aprsWinlinkCommands => 'Comandos APRSLink';

  @override
  String get aprsJokeCommands => 'Comandos JOKE';

  @override
  String get aprsWinlinkListMail => 'Listar correo pendiente';

  @override
  String get aprsWinlinkReadMail => 'Leer correo';

  @override
  String get aprsWinlinkGateways => 'Buscar 3 pasarelas cercanas';

  @override
  String get aprsWinlinkAliases => 'Listar alias de correo';

  @override
  String get aprsWinlinkHelp => 'Ayuda';

  @override
  String get aprsWinlinkInfo => 'Información del servicio';

  @override
  String get aprsWinlinkLogoff => 'Cerrar sesión';

  @override
  String get aprsWinlinkMessageNumber =>
      'Número de mensaje de la última lista L';

  @override
  String get aprsWinlinkReplaceDraft =>
      'Esto reemplaza el borrador actual. Revise el comando y pulse Enviar; nada se envía automáticamente.';

  @override
  String get aprsWinlinkPrepareResponse =>
      'Preparar respuesta de inicio de sesión';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Configure primero su contraseña de Winlink en Ajustes. En el navegador alojado, prepare esta respuesta en la aplicación anfitriona; su contraseña nunca se comparte con el navegador.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'La contraseña de Winlink guardada es demasiado corta para este desafío o contiene un carácter solicitado que no se puede enviar por APRS. Compruebe su contraseña en Ajustes.';

  @override
  String get otaCommands => 'Comandos OTA';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - centro de la cuadrícula (aproximado)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'QSOs confirmados: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'Esperando QSL: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Puntos: $count';
  }

  @override
  String get otaStartPosition =>
      'Posición al iniciar la operación (no en directo)';

  @override
  String get otaNoPosition => 'No se informó de una posición';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'Contraer herramientas OTA';

  @override
  String get otaExpand => 'Expandir herramientas OTA';

  @override
  String get otaCheckSetup => 'Comprobar configuración';

  @override
  String get otaFindOps => 'Buscar activaciones';

  @override
  String get otaHost => 'Iniciar una activación';

  @override
  String get otaChase => 'Buscar contacto';

  @override
  String get otaDetails => 'Detalles';

  @override
  String get otaBeaconSettings => 'Configuración de baliza';

  @override
  String get otaHandbook => 'Manual';

  @override
  String get otaMyActivity => 'Mi actividad';

  @override
  String get otaEndOp => 'Finalizar activación';

  @override
  String get otaViewOp => 'Ver activación';

  @override
  String get otaOnAir => 'Activaciones anunciadas por radio';

  @override
  String get otaGuide =>
      'Los comandos permanecen en este hilo OTA. CHASE necesita un informe de posición; el QSL del activador completa el contacto. Un ACK de APRS confirma la entrega, no un QSO. Las consultas son manuales y comparten los límites de frecuencia del bot.';

  @override
  String get otaPositionHelp =>
      'Envíe un informe de posición APRS nativo en un plazo de 5 minutos, desde el mismo indicativo y SSID. Una cuadrícula escrita no cuenta. Para activar, tanto el comando como la baliza deben llegar a OTA por RF. Compruebe la ruta de la baliza por separado; su ubicación será pública.';

  @override
  String otaWaitingPosition(String station) {
    return 'Esperando la posición de $station (plazo de 5 minutos; la entrega puede demorarse)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Buscando contacto con $station: esperando el QSL del activador';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Retransmitido desde $station: esperando su QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO confirmado por $station';
  }

  @override
  String otaHosting(String station) {
    return 'Activación: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station no tiene una activación en curso';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Quedan aproximadamente $minutes min';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA indica que quedan $minutes min, $cap min hasta el límite de 2 horas';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSOs, $waiting esperando QSL, $points puntos';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages páginas recibidas; se muestran $shown/$total estaciones';
  }

  @override
  String get otaNoneReported => 'No se anunciaron estaciones en esta respuesta';

  @override
  String get otaUncertain =>
      'Páginas de respuesta contradictorias. Actualice antes de usar esta lista.';

  @override
  String get otaStale =>
      'El estado puede estar desactualizado; solicite una actualización';

  @override
  String get otaOpenFailed => 'No se pudo abrir el sitio web de APRS OTA.';

  @override
  String get otaPrepareCommand => 'Preparar comando OTA';

  @override
  String get otaCommand => 'Mensaje a OTA';

  @override
  String get otaCommandHelp =>
      'Edite el comando o añada un saludo. Usar comando lo coloca en el editor; pulse Enviar cuando esté listo.';

  @override
  String get otaUseCommand => 'Usar comando';

  @override
  String get otaReplaceDraft => 'Este comando sustituirá su borrador actual.';

  @override
  String get otaBlastWarning =>
      'BLAST envía muchos mensajes por un canal RF compartido. Añada su texto y úselo con moderación.';

  @override
  String get otaDoneWarning =>
      'Durante una activación, cada DONE finaliza su propia activación, aunque añada el indicativo de otro activador. La despedida se guarda, no se envía a quienes buscan contacto.';

  @override
  String get otaRfRequired =>
      'HOST y el QSL del activador solo usan RF. Se requiere una radio APRS conectada y disponible; no hay alternativa por internet. La ruta de la baliza es independiente.';

  @override
  String get otaUnavailable =>
      'La transmisión OTA no está disponible. Compruebe su indicativo, radio, permiso de transmisión y enlace seleccionado.';

  @override
  String get otaSingleMessage =>
      'Los comandos OTA deben caber en un único mensaje APRS. Acorte el texto; los comandos no pueden dividirse.';

  @override
  String otaCooldown(int seconds) {
    return 'Espera entre consultas/comandos OTA: aproximadamente $seconds segundos. Otros clientes también pueden consumir su cuota del bot.';
  }

  @override
  String get mapWeatherRadar => 'Radar meteorológico (EE. UU.)';

  @override
  String get mapLayers => 'Capas';

  @override
  String get mapLayerTracks => 'Trazas APRS';

  @override
  String get mapLayerAirplanes => 'Aviones';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Pasarelas Winlink';

  @override
  String get mapLayerMeshCore => 'Estaciones MeshCore';

  @override
  String get mapWeatherRadarLoading => 'Cargando radar...';

  @override
  String get mapWeatherRadarOffline => 'Radar oculto en modo sin conexión';

  @override
  String get mapWeatherRadarPaused => 'Radar en pausa';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar no disponible; reintento cada 5 minutos';

  @override
  String get mapWeatherRadarStale => 'Radar de hace 15 minutos o más; oculto';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Algunas teselas del radar no están disponibles';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Error al actualizar; se muestra el radar anterior';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Observado: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Opacidad';

  @override
  String get mapWeatherRadarLegend =>
      'Leyenda de reflectividad base NEXRAD en dBZ';

  @override
  String get commsTransferFile => 'Transferir archivo...';

  @override
  String get fileTransferChoose => 'Elegir archivo';

  @override
  String get fileTransferCallsign => 'Indicativo de destino (incluido el SSID)';

  @override
  String get fileTransferTransmit => 'Transmitir';

  @override
  String get fileTransferAccept => 'Aceptar';

  @override
  String get fileTransferReject => 'Rechazar';

  @override
  String get fileTransferResume => 'Reanudar';

  @override
  String get fileTransferSave => 'Guardar archivo...';

  @override
  String get fileTransferWarning =>
      'Usa PACSAT sobre AX.25. Acuerde primero una frecuencia dedicada a paquetes con la otra estación. No transfiera archivos por el canal APRS compartido. Tamaño máximo del archivo: 64 KiB.';

  @override
  String get fileTransferQueued => 'En cola';

  @override
  String get fileTransferOutgoingOffer => 'Esperando aceptación';

  @override
  String get fileTransferIncomingOffer => 'Oferta de archivo';

  @override
  String get fileTransferReceiving => 'Recibiendo';

  @override
  String get fileTransferSending => 'Transmitiendo';

  @override
  String get fileTransferVerifying => 'Verificando y guardando';

  @override
  String get fileTransferCompleted => 'Completado';

  @override
  String get fileTransferRejected => 'Rechazado';

  @override
  String get fileTransferCanceled => 'Cancelado';

  @override
  String get fileTransferCancelNote =>
      'Un paquete ya enviado a la radio aún puede transmitirse.';

  @override
  String get fileTransferNoResponse => 'Sin respuesta';

  @override
  String get fileTransferPaused => 'En pausa';

  @override
  String get fileTransferExpired => 'Oferta caducada';

  @override
  String get fileTransferFailed => 'Fallido';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original bytes originales / $sent bytes por radio';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total bytes confirmados';
  }

  @override
  String fileTransferError(String detail) {
    return 'Transferencia de archivo: $detail';
  }

  @override
  String get fileTransferTooLarge => 'El archivo supera los 64 KiB';

  @override
  String get fileTransferUnconfirmed =>
      'Sin confirmación de cola. Compruebe el chat antes de volver a transmitir.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size bytes)';
  }

  @override
  String get aprsOutbox => 'Bandeja de salida APRS';

  @override
  String get aprsLinkAutomatic => 'Automático';

  @override
  String get aprsLinkRfOnly => 'Solo RF';

  @override
  String get aprsLinkInternetOnly => 'Solo internet';

  @override
  String get aprsLinkBoth => 'RF + internet';

  @override
  String get aprsObservations => 'Observaciones de recepción';

  @override
  String get aprsObservationsHelp =>
      'Últimas 1.000 observaciones de decodificadores. El historial nunca demuestra alcance RF actual.';

  @override
  String get aprsObservationDirect => 'RF directa';

  @override
  String get aprsObservationDigipeated => 'RF repetida';

  @override
  String get aprsObservationThirdParty => 'Paquete de terceros';

  @override
  String get aprsObservationLoopback => 'Bucle local';

  @override
  String get aprsObservationInvalid => 'APRS no válido';

  @override
  String get aprsObservationLive => 'En vivo';

  @override
  String get aprsObservationHistory => 'Histórico';

  @override
  String get aprsObservationPending => 'Aún no archivado';

  @override
  String get aprsObservationSameDecoder =>
      'Decodificación repetida en este enlace';

  @override
  String get aprsObservationOtherDecoder => 'Otro decodificador en este enlace';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Error del archivo de observaciones: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'No se recibió confirmación. El borrador se conserva; revise la bandeja de salida antes de reenviarlo.';

  @override
  String get aprsOutboxEmpty => 'No hay mensajes APRS salientes';

  @override
  String get aprsDeliveryQueued => 'En cola';

  @override
  String get aprsDeliverySent => 'Enviado al transporte';

  @override
  String get aprsDeliveryDigipeated => 'Recibido mediante repetidor digital';

  @override
  String get aprsDeliveryDelivered => 'Confirmado';

  @override
  String get aprsDeliveryRejected => 'Rechazado';

  @override
  String get aprsDeliveryFailed => 'Sin confirmación';

  @override
  String get aprsDeliveryPaused => 'En pausa';

  @override
  String get aprsDeliveryStopped => 'Detenido';

  @override
  String get aprsRetryResume => 'Reintentar / reanudar';

  @override
  String get aprsStopRetries => 'Detener reintentos';

  @override
  String get aprsStopNote =>
      'El envío al transporte no confirma la entrega. Detener evita reintentos; una copia ya enviada puede transmitirse todavía.';

  @override
  String get aprsRetrySettings =>
      'Reintentos predeterminados para mensajes nuevos';

  @override
  String get aprsRetryAttempts => 'Intentos totales';

  @override
  String get aprsRetrySeconds => 'Espera base (segundos)';

  @override
  String get aprsEmptyMessage => 'Introduzca un mensaje APRS.';

  @override
  String get aprsControlChars =>
      'Los mensajes APRS no pueden contener caracteres de control como saltos de línea o tabulaciones.';

  @override
  String get aprsReservedText =>
      'El texto APRS no puede contener llaves, barras verticales ni tildes (~).';

  @override
  String get aprsTooLong => 'El mensaje APRS supera el límite de 20 partes.';

  @override
  String get aprsInvalidAddress =>
      'Indicativo, destino o ruta APRS no válidos.';

  @override
  String aprsSendFailed(String detail) {
    return 'Error en la solicitud APRS: $detail';
  }

  @override
  String get tipsTitle => 'Consejos';

  @override
  String get tipsShowOnStart => 'Mostrar al iniciar';

  @override
  String get tipsPrevious => 'Anterior';

  @override
  String get tipsNext => 'Siguiente';

  @override
  String get tipsDone => 'Hecho';

  @override
  String get tipsTodo => 'Pendiente';

  @override
  String tipsOpenSettings(String tab) {
    return 'Abrir Configuración / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return 'Abrir $feature';
  }

  @override
  String tipsPosition(int current) {
    return 'Consejo #$current';
  }

  @override
  String get tipsLicenseTitle =>
      'Activar las funciones de transmisión de HTCommander';

  @override
  String get tipsLicenseBody =>
      'Si tiene una licencia de radioaficionado, introduzca su indicativo y elija un ID de estación de 0 a 15 en Configuración / Licencia. Seleccione «Permitir que esta aplicación transmita» y guarde. Esto activa la mensajería, el correo Winlink, el terminal, el BBS y otras funciones de transmisión. Active la transmisión solo si su licencia lo permite.';

  @override
  String get tipsWinlinkTitle => 'Configurar el correo Winlink';

  @override
  String get tipsWinlinkBody =>
      'Cree una cuenta en Winlink.org para su indicativo; después introduzca la contraseña de su cuenta Winlink en Configuración / Winlink y guarde. Con el indicativo y el permiso de transmisión configurados, se activa la pestaña Correo. La contraseña de Winlink es distinta del código de acceso de APRS-IS.';

  @override
  String get tipsAprsIsTitle => 'Conectarse a APRS por Internet';

  @override
  String get tipsAprsIsBody =>
      'En Configuración / APRS, active APRS-IS, elija una región de servidor e introduzca el código de acceso de APRS-IS para su indicativo autorizado. Elija un radio de recepción y guarde. APRS-IS permite seguir estaciones cercanas e intercambiar mensajes APRS por Internet sin una pasarela de radio local.';

  @override
  String get tipsPushTitle => 'Recibir notificaciones push de APRS';

  @override
  String get tipsPushBody =>
      'En Android o iOS, active primero APRS-IS con un código de acceso válido. Después active las notificaciones de APRS en la nube en Configuración / APRS y permita las notificaciones cuando se le solicite. Así podrá recibir avisos de mensajes dirigidos a su estación mientras la aplicación esté en segundo plano. Esta opción no está disponible en equipos de escritorio ni en la web.';

  @override
  String get tipsSatelliteTitle => 'Explorar el modo satélite';

  @override
  String get tipsSatelliteBody =>
      'Active la compatibilidad con satélites en Configuración / Aplicación para mostrar la pestaña de satélites. Configure su ubicación en Configuración / Licencia o use GPS para obtener predicciones de pases para su estación. Abra la pestaña de satélites para explorar los próximos pases y las funciones de seguimiento por radio disponibles.';

  @override
  String get tipsFccTitle =>
      'Consultar indicativos de radioaficionados de EE. UU. sin conexión';

  @override
  String get tipsFccBody =>
      'Abra Búsqueda de indicativo desde el menú Ayuda y descargue la base de datos de indicativos de la FCC. Después podrá consultar operadores de radioaficionado de EE. UU. sin conexión a Internet. Mantenga actualizada la base de datos para reflejar los cambios recientes de licencias. Las bases de datos sin conexión pueden descargarse en aplicaciones nativas, no en navegadores web.';

  @override
  String get tipsGatewaysTitle => 'Encontrar pasarelas Winlink sin conexión';

  @override
  String get tipsGatewaysBody =>
      'En Configuración / Winlink, descargue el directorio de pasarelas Winlink sin conexión antes de quedarse sin acceso a Internet. En Mapa, active «Mostrar pasarelas Winlink» para encontrar pasarelas cercanas y sus frecuencias. Seleccione una pasarela compatible para sincronizar el correo. Las descargas requieren Internet y no están disponibles en la web.';

  @override
  String get tipsSpeechTitle => 'Convertir la voz recibida en texto';

  @override
  String get tipsSpeechBody =>
      'En plataformas con audio compatible, abra Configuración / Comunicaciones para configurar el reconocimiento de voz. En equipos de escritorio, elija y descargue un modelo de reconocimiento y seleccione su idioma. Android usa el reconocimiento local del dispositivo. En Comunicaciones, active el reconocimiento de voz y reciba audio de radio para ver las transcripciones. La disponibilidad depende del dispositivo; no se admite en la web ni en iOS.';

  @override
  String get tipsFirstMailTitle => 'Enviar su primer correo Winlink';

  @override
  String get tipsFirstMailBody =>
      'Tras configurar su cuenta Winlink, abra Correo y redacte un mensaje de prueba breve. Póngalo en cola para enviarlo y después sincronice con una pasarela Winlink compatible. También puede seleccionar una pasarela en Mapa e iniciar la sincronización del correo. Use mensajes y archivos adjuntos pequeños para acelerar las transferencias por radio.';

  @override
  String get tipsWeatherTitle =>
      'Obtener un boletín meteorológico mediante APRS';

  @override
  String get tipsWeatherBody =>
      'Con el indicativo y el permiso de transmisión configurados, abra el menú de la pestaña APRS y elija «Solicitar un boletín meteorológico». Seleccione ubicación, hora y tipo de informe, y envíe la solicitud a WxBot. Necesita una ruta APRS hasta el servicio, mediante APRS-IS o una pasarela de radio; las respuestas aparecen como mensajes APRS.';

  @override
  String get tipsSmsTitle => 'Enviar un SMS mediante APRS';

  @override
  String get tipsSmsBody =>
      'Abra el menú de la pestaña APRS y elija APRS SMS. Introduzca un número de teléfono compatible y un mensaje breve. El destinatario debe aceptar primero el servicio de la pasarela mediante el enlace del diálogo SMS. Se requiere una ruta APRS hasta el servicio. Los países y formatos de número admitidos se explican en el diálogo.';

  @override
  String get tipsLocationTitle => 'Configurar la ubicación de su estación';

  @override
  String get tipsLocationBody =>
      'En Configuración / Licencia, elija una ubicación manual o una fuente GPS disponible. Una ubicación correcta mejora los mapas APRS, las búsquedas de pasarelas cercanas y las predicciones de pases de satélites. Actualice la ubicación manual cuando se desplace.';

  @override
  String get tipsContactsTitle => 'Guardar estaciones útiles en Contactos';

  @override
  String get tipsContactsBody =>
      'Use Contactos para guardar estaciones con las que suele intercambiar mensajes o conectarse. Añada estaciones APRS útiles, pasarelas Winlink y estaciones de radio por paquetes para encontrarlas rápidamente sin volver a escribir sus indicativos.';

  @override
  String get tipsPacketsTitle => 'Ver qué ocurre en las frecuencias de radio';

  @override
  String get tipsPacketsBody =>
      'Abra Paquetes para examinar el tráfico de paquetes recibido y los datos decodificados. Es útil para aprender APRS o diagnosticar problemas de una conexión de radio. Escuchar sin transmitir no requiere activar la transmisión.';

  @override
  String get commsOriginalSpeech => 'Reconocimiento de voz original';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Voz a texto: audio en cola $queueMs ms; última decodificación $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled =>
      'Usar una fuente de mapas personalizada';

  @override
  String get settingsCustomMapUrl => 'URL de las teselas del mapa';

  @override
  String get settingsCustomMapAttribution => 'Atribución (opcional)';

  @override
  String get settingsCustomMapHelp =>
      'Use una URL de teselas ráster XYZ en Web Mercator (PNG, JPEG o WebP). Respete la atribución y las condiciones del proveedor; descargue mapas sin conexión solo si está permitido. En la web, el servidor debe permitir CORS y las páginas HTTPS requieren teselas HTTPS. Las teselas personalizadas conservan sus colores originales en modo oscuro.';

  @override
  String get settingsCustomMapInvalid =>
      'Introduzca una URL ráster XYZ HTTP/HTTPS válida con los tres marcadores de coordenadas del ejemplo. Las páginas HTTPS requieren teselas HTTPS.';

  @override
  String get mapDownloadFailed =>
      'No se pudo descargar el mapa. Algunas teselas pueden no estar en la caché; consulte la pestaña Depuración e inténtelo de nuevo.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'Archivo';

  @override
  String get menuConnect => 'Conectar...';

  @override
  String get menuDisconnect => 'Desconectar';

  @override
  String get menuSettings => 'Configuración...';

  @override
  String get menuExit => 'Salir';

  @override
  String get menuRadios => 'Radios';

  @override
  String get menuDualWatch => 'Doble escucha';

  @override
  String get menuScan => 'Escaneo';

  @override
  String get menuRegions => 'Regiones';

  @override
  String get menuFmRadio => 'Radio FM...';

  @override
  String get menuExportChannels => 'Exportar canales...';

  @override
  String get menuImportChannels => 'Importar canales...';

  @override
  String get menuMacRadio => 'Radio';

  @override
  String get menuMacDisplay => 'Pantalla';

  @override
  String get fmRadioTitle => 'Radio FM';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Apagada';

  @override
  String get fmRadioPowerTooltip => 'Encender o apagar la radio FM';

  @override
  String get radioPowerTooltip => 'Encender o apagar la radio';

  @override
  String get radioPoweredOff => 'La radio está apagada';

  @override
  String get fmRadioSeekDownTooltip => 'Buscar hacia abajo';

  @override
  String get fmRadioStepDownTooltip => 'Bajar frecuencia';

  @override
  String get fmRadioStopTooltip => 'Apagar';

  @override
  String get fmRadioStepUpTooltip => 'Subir frecuencia';

  @override
  String get fmRadioSeekUpTooltip => 'Buscar hacia arriba';

  @override
  String get fmRadioStationsHeader => 'Emisoras preferidas';

  @override
  String get fmRadioAddStationTooltip => 'Añadir la frecuencia actual';

  @override
  String get fmRadioNoStations => 'No hay emisoras preferidas';

  @override
  String get fmRadioStationNameLabel => 'Nombre de la emisora';

  @override
  String get fmRadioRenameTitle => 'Nombre de la emisora';

  @override
  String get fmRadioDeleteTitle => 'Eliminar emisora';

  @override
  String fmRadioDeleteMessage(String name) {
    return '¿Quitar «$name» de tus emisoras preferidas?';
  }

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get stationConnectErrorTitle => 'No se puede conectar';

  @override
  String get stationConnectErrorEdit => 'Editar contacto';

  @override
  String stationConnectErrorRegion(String region) {
    return 'No se encontró en la radio la región «$region» configurada para este contacto. ¿Desea editar el contacto?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'No se encontró en la radio el canal «$channel» configurado para este contacto. ¿Desea editar el contacto?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'No hay ningún canal configurado para este contacto. ¿Desea editar el contacto?';

  @override
  String get aboutCheckForUpdates => 'Buscar actualizaciones';

  @override
  String aboutVersionAuthor(String version) {
    return 'Versión $version\nYlian Saint-Hilaire, KK7VZT\nCódigo abierto, licencia Apache 2.0';
  }

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageHint =>
      'Elija el idioma que usa la aplicación. «Predeterminado del sistema» sigue el idioma de su dispositivo.';

  @override
  String get settingsThemeMode => 'Tema';

  @override
  String get settingsThemeModeHint =>
      'Elija la apariencia clara u oscura. «Predeterminado del sistema» sigue la configuración de su dispositivo.';

  @override
  String get settingsThemeModeSystem => 'Predeterminado del sistema';

  @override
  String get settingsThemeModeLight => 'Claro';

  @override
  String get settingsThemeModeDark => 'Oscuro';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get languageEnglish => 'Inglés';

  @override
  String get languageFrench => 'Francés';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageChinese => 'Chino';

  @override
  String get languageJapanese => 'Japonés';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'Alemán';

  @override
  String get languagePolish => 'Polaco';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get menuAudio => 'Audio';

  @override
  String get menuAudioEnabled => 'Audio activado';

  @override
  String get menuSoftwareModem => 'Módem por software';

  @override
  String get menuModemDisabled => 'Desactivado';

  @override
  String get menuAprsModem => 'Módem APRS';

  @override
  String get menuView => 'Ver';

  @override
  String get menuRadio => 'Radio';

  @override
  String get menuTabs => 'Pestañas';

  @override
  String get menuTabNames => 'Nombres de pestañas';

  @override
  String get menuTabsOnRight => 'Pestañas a la derecha';

  @override
  String get menuAllChannels => 'Todos los canales';

  @override
  String get menuChannelFrequency => 'Frecuencia del canal';

  @override
  String get menuStatusBar => 'Barra de estado';

  @override
  String get menuHelp => 'Ayuda';

  @override
  String get menuRadioInformation => 'Información de la radio...';

  @override
  String get menuRadioBackup => 'Copia de seguridad de la radio...';

  @override
  String get menuRadioRestore => 'Restaurar radio...';

  @override
  String get radioBackupUnavailable =>
      'Conecta una radio desbloqueada con los canales cargados antes de crear o restaurar una copia de seguridad.';

  @override
  String get radioBackupIncomplete =>
      'Faltan canales o ajustes de la radio en la copia de seguridad.';

  @override
  String get radioBackupInvalid =>
      'El archivo seleccionado no es una copia de seguridad válida de una radio HTCommander.';

  @override
  String get radioBackupIncompatible =>
      'Esta copia de seguridad no coincide con el modelo de la radio conectada o con su estructura de canales o ajustes.';

  @override
  String get radioBackupSaved => 'Copia de seguridad de la radio guardada.';

  @override
  String get radioBackupDownloadStarted =>
      'Se inició la descarga de la copia de seguridad de la radio.';

  @override
  String get radioBackupSaveFailed =>
      'No se pudo guardar la copia de seguridad de la radio.';

  @override
  String get radioBackupOpenFailed =>
      'No se pudo abrir el archivo de copia de seguridad de la radio.';

  @override
  String radioRestoreConfirm(String radioName) {
    return '¿Restaurar esta copia de seguridad en $radioName? Se sobrescribirán todos los canales y los ajustes de radio incluidos. Esta acción no se puede deshacer. Los emparejamientos Bluetooth no se modificarán.';
  }

  @override
  String get radioRestoreAction => 'Restaurar copia de seguridad';

  @override
  String get radioRestoreInterrupted =>
      'La restauración de la radio no se completó. Es posible que algunos canales ya se hayan modificado.';

  @override
  String get radioRestoreSent =>
      'Se enviaron los comandos de restauración. Comprueba los canales y ajustes de la radio antes de usarla.';

  @override
  String get radioRegionTransferFailed =>
      'Se agotó el tiempo de espera al cargar los canales de la radio.';

  @override
  String get menuGpsInformation => 'Información GPS...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Buscar actualizaciones...';

  @override
  String get menuCheckForUpdates => 'Buscar actualizaciones';

  @override
  String get menuAbout => 'Acerca de...';

  @override
  String get tabComms => 'Comunicaciones';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Mapa';

  @override
  String get tabMail => 'Correo';

  @override
  String get tabTerminal => 'Terminal';

  @override
  String get tabContacts => 'Contactos';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Paquetes';

  @override
  String get tabDebug => 'Depuración';

  @override
  String get tabRadio => 'Radio';

  @override
  String get stateDisconnected => 'Desconectado';

  @override
  String get stateConnecting => 'Conectando...';

  @override
  String get stateConnected => 'Conectado';

  @override
  String get stateUnableToConnect => 'No se puede conectar';

  @override
  String get radioCannotConnectTitle => 'No se puede conectar a la radio';

  @override
  String get radioCannotConnectBody =>
      'Acerque la radio y vuelva a intentarlo. Asegúrese también de que la radio no esté conectada a otro dispositivo o aplicación. Si lo está, desconéctela allí antes de volver a conectarla en HTCommander.';

  @override
  String get radioCannotConnectImageDescription =>
      'El icono de radio conectada y el botón de desconexión en la aplicación del fabricante';

  @override
  String get stateAccessDenied => 'Acceso denegado';

  @override
  String get stateSelectRadio => 'Seleccionar una radio';

  @override
  String statusBattery(int percent) {
    return 'Batería: $percent %';
  }

  @override
  String get statusCheckingBluetooth => 'Comprobando Bluetooth...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth no disponible';

  @override
  String get statusBluetoothNotAuthorized => 'Permiso de Bluetooth denegado';

  @override
  String get statusScanningForRadios => 'Buscando radios...';

  @override
  String get statusErrorScanning => 'Error al buscar radios';

  @override
  String get statusNoCompatibleRadios => 'No se encontraron radios compatibles';

  @override
  String get statusAllRadiosConnected => 'Todas las radios ya están conectadas';

  @override
  String statusConnectingTo(String name) {
    return 'Conectando a $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Conectado a $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Error al conectar a $name';
  }

  @override
  String get statusDisconnecting => 'Desconectando...';

  @override
  String get settingsTabLicense => 'Licencia';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Comunicaciones';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Conéctate a un nodo AllStarLink por internet usando IAX2.';

  @override
  String get settingsAllStarNodes => 'Nodos guardados';

  @override
  String get settingsAllStarNoNodes =>
      'Aún no hay nodos configurados. Añade un nodo para conectarte.';

  @override
  String get settingsAllStarAddNode => 'Añadir nodo';

  @override
  String get settingsAllStarEditNode => 'Editar nodo';

  @override
  String get settingsAllStarNodeName => 'Nombre';

  @override
  String get settingsAllStarNodeNameHint => 'p. ej. Mi repetidor';

  @override
  String get settingsAllStarNodeHost => 'Host';

  @override
  String get settingsAllStarNodePort => 'Puerto';

  @override
  String get settingsAllStarNodeUser => 'Usuario IAX';

  @override
  String get settingsAllStarNodeSecret => 'Secreto IAX';

  @override
  String get settingsAllStarNodeNumber => 'Número de nodo';

  @override
  String get settingsAllStarNodeHelp =>
      'El host, el usuario IAX y el secreto provienen del iax.conf del nodo; el número de nodo es el nodo AllStarLink al que quieres conectarte.';

  @override
  String get settingsAllStarDeleteNode => 'Eliminar nodo';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return '¿Quitar «$name» de tus nodos guardados?';
  }

  @override
  String get settingsAllStarAccount => 'Cuenta de AllStarLink';

  @override
  String get settingsAllStarAccountIntro =>
      'Usa tu cuenta del portal de AllStarLink para conectarte a nodos públicos (WT) sin credenciales por nodo.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Introduzca la contraseña de la cuenta del portal AllStarLink de su indicativo.';

  @override
  String get settingsAllStarAccountPassword => 'Contraseña de la cuenta';

  @override
  String get settingsAllStarAuthenticate => 'Autenticar';

  @override
  String get settingsAllStarReauthenticate => 'Volver a autenticar';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Autorizado como $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'No autorizado';

  @override
  String get settingsAllStarAuthSuccess => 'Autenticación correcta.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Error de autenticación: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Configura tu indicativo en los ajustes de Indicativo antes de autenticarte.';

  @override
  String get settingsAllStarAuthMode => 'Autenticación';

  @override
  String get settingsAllStarAuthModeAccount => 'Cuenta (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Credenciales del nodo';

  @override
  String get settingsAllStarHostTitle => 'Alojar un nodo';

  @override
  String get settingsAllStarHostIntro =>
      'Retransmite audio entre una radio y la red AllStarLink. Obtén un número de nodo y una contraseña en allstarlink.org y luego bloquea una radio en AllStarLink en la pestaña Comms.';

  @override
  String get settingsAllStarHostPassword => 'Contraseña del nodo';

  @override
  String get settingsAllStarHostPort => 'Puerto IAX';

  @override
  String get settingsAllStarHostRegistration => 'Registro';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'Ninguno (privado)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Permitir conexiones de Web Transceiver';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Permite que las personas que usan el cliente público Web Transceiver de AllStarLink se conecten a tu nodo. El token del portal de cada interlocutor se verifica con AllStarLink.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'El alojamiento requiere reenviar el puerto UDP $port a este equipo. Como operador de control, eres responsable de todo el audio retransmitido a RF.';
  }

  @override
  String get settingsTabServers => 'Servidores';

  @override
  String get settingsTabMap => 'Mapa';

  @override
  String get settingsTabLimits => 'Límites';

  @override
  String get settingsTabApplication => 'Aplicación';

  @override
  String get settingsAdd => 'Agregar';

  @override
  String get settingsRemove => 'Quitar';

  @override
  String get settingsDownload => 'Descargar';

  @override
  String get settingsRetry => 'Reintentar';

  @override
  String get settingsPreview => 'Vista previa';

  @override
  String get settingsNone => 'Ninguno';

  @override
  String get settingsLicenseInfo =>
      'En los Estados Unidos, necesita una licencia de radioaficionado para transmitir. Consulte el sitio web de la ARRL para obtener más información sobre cómo obtener una licencia.';

  @override
  String get settingsCallSignStationId => 'Indicativo e ID de estación';

  @override
  String get settingsCallSign => 'Indicativo';

  @override
  String get settingsCallSignHint => 'ej. W1AW';

  @override
  String get settingsStationId => 'ID de estación';

  @override
  String get settingsAllowTransmit => 'Permitir que esta aplicación transmita';

  @override
  String get settingsCallSignHelp =>
      'Introduzca un indicativo válido (al menos 3 caracteres) para habilitar la transmisión';

  @override
  String get settingsLocation => 'Ubicación';

  @override
  String get settingsLocationInfo =>
      'Elija de dónde proviene su ubicación actual. Se envía a la radio y se usa para APRS-IS y el seguimiento de satélites.';

  @override
  String get settingsLocationSourceGps => 'Desde GPS (radio o GPS serie)';

  @override
  String get settingsLocationSourceManual => 'Establecer manualmente';

  @override
  String get settingsLocationSourcePhone =>
      'Usar la ubicación de este dispositivo';

  @override
  String get settingsLocationPhoneDenied =>
      'El acceso a la ubicación fue denegado o no está disponible. HTCommander no puede usar la ubicación de este dispositivo.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Abrir ajustes';

  @override
  String get settingsLocationLatitude => 'Latitud';

  @override
  String get settingsLocationLongitude => 'Longitud';

  @override
  String get settingsLocationSelectOnMap => 'Seleccionar en el mapa…';

  @override
  String get settingsLocationNotSet =>
      'No se ha establecido ninguna ubicación. Seleccione una ubicación en el mapa.';

  @override
  String get locationPickerTitle => 'Seleccionar ubicación';

  @override
  String get locationPickerHint =>
      'Desplace y amplíe el mapa para que el marcador quede sobre su ubicación y luego pulse Aceptar.';

  @override
  String get settingsAprsIntro =>
      'Configure las rutas de enrutamiento APRS para la transmisión de paquetes.';

  @override
  String get settingsAprsRoutes => 'Rutas APRS';

  @override
  String get settingsAprsIsTitle => 'Puerta de enlace a Internet';

  @override
  String get settingsAprsIsIntro =>
      'Conéctese a la red APRS-IS para enviar y recibir paquetes APRS a través de Internet y enlazar paquetes entre Internet y RF.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Configure su indicativo en la pestaña Licencia para habilitar APRS-IS.';

  @override
  String get settingsAprsIsEnable => 'Habilitar APRS-IS';

  @override
  String get settingsAprsIsPasscode => 'Código de acceso';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Código de acceso para $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint =>
      'Introduzca su código de acceso APRS-IS';

  @override
  String get settingsAprsIsServer => 'Servidor';

  @override
  String get settingsAprsIsServerRegion => 'Región del servidor';

  @override
  String get settingsAprsIsRegionWorldwide => 'Mundial';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'Norteamérica';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'Sudamérica';

  @override
  String get settingsAprsIsRegionEurope => 'Europa';

  @override
  String get settingsAprsIsRegionAsia => 'Asia';

  @override
  String get settingsAprsIsRegionOceania => 'Oceanía';

  @override
  String get settingsAprsIsRegionCustom => 'Personalizado';

  @override
  String get settingsAprsIsRange => 'Alcance';

  @override
  String get settingsAprsIsRangeOff => 'Solo mensajes para mí';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles millas';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Centro (último GPS)';

  @override
  String get settingsAprsIsNoPosition => 'Aún no hay posición GPS';

  @override
  String get settingsAprsIsRangeHelp =>
      'Reciba tráfico APRS dentro de este alcance de su última posición GPS confirmada, obtenida de una radio o GPS serie.';

  @override
  String get settingsAprsIsGateToRf =>
      'Enlazar mensajes de Internet a RF (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Transmita mensajes de Internet por RF para las estaciones escuchadas localmente durante la última hora. Requiere una radio con un canal APRS.';

  @override
  String get settingsAprsCloudNotifications =>
      'Notificaciones push (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Regístrese en el servidor aprs.meshcentral.com para recibir los mensajes APRS dirigidos a su estación como notificaciones push, incluso cuando la aplicación está cerrada. Requiere que APRS-IS esté habilitado con un código de acceso válido.';

  @override
  String get settingsAprsFiTitle => 'Recuperación de APRS.fi';

  @override
  String get settingsAprsFiIntro =>
      'Proporcione su clave API personal de aprs.fi para obtener los mensajes APRS dirigidos a usted que se recibieron mientras esta aplicación estaba desconectada. Los mensajes se combinan con los que ya tiene.';

  @override
  String get settingsAprsFiApiKey => 'Clave API de aprs.fi';

  @override
  String get settingsAprsFiApiKeyHint => 'Introduzca su clave API de aprs.fi';

  @override
  String get settingsAprsFiTestNoKey => 'Introduzca primero una clave API.';

  @override
  String get settingsAprsFiTestNoCallSign => 'Configure primero su indicativo.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'Mensajes de prueba de APRS.fi';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Correcto, se encontraron $count mensaje(s).';
  }

  @override
  String get settingsEditRoute => 'Editar ruta';

  @override
  String get settingsEditRouteProtected =>
      'La ruta integrada no se puede editar';

  @override
  String get settingsDeleteRoute => 'Eliminar ruta';

  @override
  String get settingsDeleteRouteProtected =>
      'La ruta integrada no se puede eliminar';

  @override
  String get settingsMoveRouteUp => 'Mover arriba';

  @override
  String get settingsMoveRouteDown => 'Mover abajo';

  @override
  String get settingsCommsIntro =>
      'Configure los ajustes de reconocimiento y síntesis de voz.';

  @override
  String get settingsSpeechToText => 'Reconocimiento de voz';

  @override
  String get settingsSpeechAdvanced => 'Opciones avanzadas';

  @override
  String get settingsSpeechToTextInfo =>
      'Transcribe a texto el audio de radio recibido. Funciona completamente sin conexión en este dispositivo.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Sugerir indicativos conocidos en las transcripciones finales';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Corrige posibles errores solo si coincide una única estación conocida. Los indicativos válidos no se modifican.';

  @override
  String get settingsSpeechReplacements => 'Sustituciones en la transcripción';

  @override
  String get settingsSpeechReplacementsHelp =>
      'Introduce una frase y su sustitución por línea, por ejemplo: cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'Usa una frase distinta y no vacía en cada línea, seguida de => y la sustitución.';

  @override
  String get settingsSpeechAlerts => 'Alertas de voz';

  @override
  String get settingsSpeechAlertsHelp =>
      'Avisar cuando tu indicativo o un término vigilado aparezca en una transcripción final mientras HTCommander esté en segundo plano.';

  @override
  String get settingsSpeechAlertTerms =>
      'Indicativos y palabras clave vigilados';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Introduce un indicativo o palabra clave por línea. Tu indicativo configurado siempre se incluye.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Usa como máximo 64 términos, con un máximo de 80 caracteres cada uno.';

  @override
  String get settingsModel => 'Modelo';

  @override
  String get settingsRecognitionLanguage => 'Idioma de reconocimiento';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Los cambios de idioma surten efecto la próxima vez que se inicie el motor.';

  @override
  String get settingsStatus => 'Estado';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Modelo instalado$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Descargando modelo… $percent %';
  }

  @override
  String get settingsDownloadingModel => 'Descargando modelo…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Instalando modelo… $percent %';
  }

  @override
  String get settingsInstallingModel => 'Instalando modelo…';

  @override
  String get settingsModelInstallError => 'No se pudo instalar el modelo.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Modelo no descargado. $downloadLabel ocurre solo una vez y se almacena en caché en este dispositivo.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received de $total';
  }

  @override
  String get settingsRemoveSttModelTitle =>
      '¿Quitar el modelo de reconocimiento de voz?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'Se eliminará el modelo «$name» descargado para liberar espacio en disco. Se volverá a descargar la próxima vez que se use.';
  }

  @override
  String get settingsTextToSpeech => 'Síntesis de voz';

  @override
  String get settingsTextToSpeechInfo =>
      'Se usa al enviar texto en modo «Voz» desde la pestaña Comunicaciones.';

  @override
  String get settingsTtsUnavailableTitle =>
      'La síntesis de voz no está disponible';

  @override
  String get settingsVoice => 'Voz';

  @override
  String get settingsSpeechRate => 'Velocidad de habla';

  @override
  String get settingsPitch => 'Tono';

  @override
  String get settingsLoadingVoices => 'Cargando voces…';

  @override
  String get settingsSystemDefault => 'Predeterminado del sistema';

  @override
  String get settingsLangAutoDetect => 'Detección automática';

  @override
  String get settingsLangChinese => 'Chino';

  @override
  String get settingsLangJapanese => 'Japonés';

  @override
  String get settingsLangKorean => 'Coreano';

  @override
  String get settingsLangCantonese => 'Cantonés';

  @override
  String get settingsWinlinkIntro =>
      'Configure los ajustes de mensajería Winlink para el correo por radio.';

  @override
  String get settingsWinlinkAccount => 'Cuenta Winlink';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsWinlinkAccountHelp =>
      'Basado en su indicativo de la pestaña Licencia';

  @override
  String get settingsPassword => 'Contraseña';

  @override
  String settingsPasswordFor(String account) {
    return 'Contraseña para $account';
  }

  @override
  String get settingsUseStationIdWinlink =>
      'Usar el ID de estación para Winlink';

  @override
  String get settingsWinlinkGzipCompression =>
      'Usar compresión GZIP con estaciones compatibles';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP solo se usa cuando la otra estación también lo admite. Las demás estaciones siguen usando la compresión estándar de Winlink.';

  @override
  String get settingsEchoLinkIntro =>
      'Configure EchoLink para comunicarse con otras estaciones a través de internet.';

  @override
  String get settingsEchoLinkAccount => 'Cuenta de EchoLink';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Basado en su indicativo de la pestaña Licencia';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Déjelo en blanco para mantener su contraseña actual.';

  @override
  String get settingsEchoLinkLocation => 'Ubicación';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Se muestra a otras estaciones en el directorio, como su ciudad y provincia.';

  @override
  String get settingsEchoLinkProxyTitle => 'Conexión de red';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Use un proxy de EchoLink para conectarse desde redes que bloquean el tráfico directo de EchoLink, como los datos móviles detrás de NAT de operador (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable =>
      'Conectar a través de un proxy de EchoLink';

  @override
  String get settingsEchoLinkProxyAuto =>
      'Seleccionar un proxy público automáticamente';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Elige un proxy público disponible por usted y se reconecta a otro si uno está ocupado. Desactívelo para introducir un proxy específico abajo.';

  @override
  String get settingsEchoLinkProxyHost => 'Host del proxy';

  @override
  String get settingsEchoLinkProxyPort => 'Puerto';

  @override
  String get settingsEchoLinkProxyPassword => 'Contraseña del proxy';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Introduzca PUBLIC para usar un proxy público. Consulte www.echolink.org/proxylist.jsp para ver los proxies públicos disponibles.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Introduzca su indicativo en la pestaña Licencia para habilitar EchoLink.';

  @override
  String get settingsEchoLinkTestSuccess => 'Las credenciales son válidas.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Contraseña incorrecta.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Su indicativo está siendo validado por EchoLink. Esto puede tardar hasta un día.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'No se pudo conectar con el servidor de directorio de EchoLink.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'No se pudieron verificar las credenciales. Consulte el registro de depuración para ver la respuesta del servidor.';

  @override
  String get settingsEchoLinkCreateAccount =>
      'Crear una nueva cuenta de EchoLink';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      '¿Aún no tiene una cuenta de EchoLink? Registre su indicativo con una dirección de correo electrónico y una nueva contraseña.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Crear cuenta';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'Crear cuenta de EchoLink';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Registre $callsign en EchoLink. Una vez creada su cuenta, debe validar su indicativo proporcionando una prueba de licencia antes de poder conectarse.';
  }

  @override
  String get settingsEchoLinkEmail => 'Correo electrónico';

  @override
  String get settingsEchoLinkEmailInvalid =>
      'Introduzca una dirección de correo electrónico válida.';

  @override
  String get settingsEchoLinkNewPassword => 'Nueva contraseña';

  @override
  String get settingsEchoLinkConfirmPassword => 'Confirmar contraseña';

  @override
  String get settingsEchoLinkPasswordMismatch =>
      'Las contraseñas no coinciden.';

  @override
  String get settingsEchoLinkCreating => 'Creando cuenta…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Cuenta creada. Valide su indicativo para activarla.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'Este indicativo ya está registrado y listo para usar.';

  @override
  String get settingsEchoLinkAccountExists =>
      'Este indicativo ya está registrado con una contraseña diferente. Introduzca su contraseña actual o restablézcala en el sitio web de EchoLink.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Su cuenta ha sido creada. Ahora debe validar su indicativo proporcionando una prueba de licencia en el sitio web de EchoLink. ¿Abrirlo ahora?';

  @override
  String get settingsEchoLinkValidateNow => 'Validar ahora';

  @override
  String get settingsServersIntro =>
      'Configure los ajustes de los servidores locales.';

  @override
  String get settingsLocalServers => 'Servidores locales';

  @override
  String get settingsEnableWebServer => 'Habilitar el servidor web';

  @override
  String get settingsWebServerPassword => 'Contraseña de acceso web';

  @override
  String get settingsWebServerPasswordHint =>
      'Déjelo en blanco para conservar la contraseña actual';

  @override
  String get settingsWebServerRequireAuth => 'Requerir autenticación';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Cualquiera que pueda conectarse al servidor puede acceder a HTCommander sin iniciar sesión.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Use HTTPS para el acceso remoto y elija una contraseña de al menos 12 caracteres.';

  @override
  String get settingsWebServerLocalOnly => 'Solo accesible desde este PC';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'Úselo con una puerta de enlace HTTPS en este PC. Los demás dispositivos de la red local no podrán conectarse directamente; la puerta de enlace local seguirá reenviando las solicitudes.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Establezca una contraseña de al menos 12 caracteres para habilitar la autenticación.';

  @override
  String get settingsEnableAgentApi =>
      'Permitir agentes de prueba (API de automatización)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agentes de prueba están controlando esta estación',
      one: 'Un agente de prueba está controlando esta estación',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agentes de prueba están controlando esta estación',
      one: 'Un agente de prueba está controlando esta estación',
    );
    return '$_temp0 - radios: $radios';
  }

  @override
  String get agentControlStop => 'Detener y deshabilitar';

  @override
  String get settingsAgentApiToken => 'Token:';

  @override
  String get settingsAgentApiCopyToken => 'Copiar token';

  @override
  String get settingsAgentApiNewToken => 'Generar un nuevo token';

  @override
  String get settingsAgentApiTokenCopied =>
      'Token del agente copiado al portapapeles';

  @override
  String get settingsAgentApiWarning =>
      'Los clientes con este token pueden leer la captura de paquetes y los registros de esta estación, bloquear radios, ejecutar el BBS y establecer conexiones XARA que realizan transmisiones. Mientras un agente esté conectado, se muestra un aviso con un botón para detenerlo. Comparta el token solo con herramientas de confianza y nunca exponga el puerto del servidor web a Internet.';

  @override
  String get settingsPort => 'Puerto:';

  @override
  String get settingsEnableAgwpeServer => 'Habilitar el servidor AGWPE';

  @override
  String get settingsEnableSmtpServer => 'Habilitar servidor SMTP local';

  @override
  String get settingsEnablePop3Server => 'Habilitar servidor POP3 local';

  @override
  String get settingsMailServerPassword => 'Contraseña del puente de correo';

  @override
  String get settingsMailServerCopyPassword =>
      'Copiar contraseña del puente de correo';

  @override
  String get settingsMailServerNewPassword =>
      'Generar nueva contraseña del puente de correo';

  @override
  String get settingsMailServerPasswordCopied =>
      'Contraseña del puente de correo copiada';

  @override
  String settingsMailServerNote(String account) {
    return 'Solo escritorio. Conecte a 127.0.0.1 con seguridad Ninguna. Use $account@winlink.org como dirección de correo y usuario, con esta contraseña del puente (no la de Winlink). SMTP pone el correo en cola hasta sincronizar Winlink. POP3 muestra la bandeja de entrada; deje los mensajes en el servidor para conservarlos en HTCommander. Las eliminaciones del cliente mueven el correo a la papelera.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Configure un indicativo, una contraseña del puente de al menos 12 caracteres ASCII imprimibles y puertos entre 1 y 65535. SMTP y POP3 deben usar puertos distintos si ambos están habilitados.';

  @override
  String get settingsEnableBbsWebServer => 'Habilitar el servidor BBS HTTP';

  @override
  String get settingsBbsWebServerNote =>
      'Ofrece un terminal web donde cualquiera que pueda acceder a este puerto puede conectarse al BBS introduciendo un indicativo válido. No se requiere contraseña.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Expón las radios conectadas a Home Assistant por MQTT. También se publican paquetes BSS y, opcionalmente, paquetes sin procesar.';

  @override
  String get settingsEnableHomeAssistant => 'Habilitar Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'URL de MQTT';

  @override
  String get settingsHomeAssistantUsername => 'Nombre de usuario';

  @override
  String get settingsHomeAssistantPassword => 'Contraseña';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Publicar todos los datos de paquetes, incluidos indicativos y ubicaciones';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Crear rastreadores de mapa para las ubicaciones de estaciones BSS';

  @override
  String get settingsHomeAssistantTestSuccess => 'Éxito: conectado al broker.';

  @override
  String get settingsMapIntroGps =>
      'Configure las fuentes de datos de GPS y de seguimiento de aviones.';

  @override
  String get settingsMapIntroNoGps =>
      'Configure las fuentes de datos de seguimiento de aviones.';

  @override
  String get settingsGpsSerialPort => 'Puerto serie GPS';

  @override
  String get settingsSerialPort => 'Puerto serie';

  @override
  String get settingsBaudRate => 'Velocidad en baudios';

  @override
  String get settingsShareGpsLocation => 'Compartir ubicación GPS serie';

  @override
  String get settingsShareGpsLocationHelp =>
      'Envía la ubicación GPS serie a la radio conectada para que difunda su posición actual.';

  @override
  String get settingsAirplaneTracking => 'Seguimiento de aviones (dump1090)';

  @override
  String get settingsServerUrl => 'URL del servidor';

  @override
  String get settingsTestConnection => 'Probar conexión';

  @override
  String get settingsTest => 'Probar';

  @override
  String get settingsTestTesting => 'Probando...';

  @override
  String get settingsTestEmptyAddress => 'Error: dirección del servidor vacía';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Error: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Correcto, $count avión(es) encontrado(s).';
  }

  @override
  String get settingsTestUnexpectedJson => 'Error: formato JSON inesperado';

  @override
  String get settingsTestTimedOut => 'Error: tiempo de espera agotado';

  @override
  String get settingsTestInvalidJson => 'Error: respuesta JSON no válida';

  @override
  String get settingsTestFailed => 'Error';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Introduce un token de RepeaterBook para probarlo.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'El token de RepeaterBook funciona. Se devolvieron $count repetidores.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'Error al probar RepeaterBook: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle =>
      'Error en la prueba de conexión';

  @override
  String get settingsLimitsIntro =>
      'Limite la cantidad de elementos de historial que se conservan entre inicios. Establezca en «Ilimitado» para conservar todo.';

  @override
  String get settingsHistoryLimits => 'Límites de historial';

  @override
  String get chatHistory => 'Historial guardado';

  @override
  String get chatShowMore => 'Mostrar más';

  @override
  String get chatReadMore => 'Leer más';

  @override
  String get settingsUnlimited => 'Ilimitado';

  @override
  String get settingsLimitAprsMessages => 'Mensajes APRS';

  @override
  String get settingsLimitPackets => 'Paquetes';

  @override
  String get settingsLimitSstvImages => 'Imágenes SSTV';

  @override
  String get settingsLimitCommEvents => 'Eventos de comunicación';

  @override
  String get settingsLimitAudioRecordings => 'Grabaciones de audio';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Espacio en disco utilizado: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'Se eliminarán las grabaciones más antiguas';

  @override
  String settingsLimitCurrent(int count) {
    return 'Actual: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return 'Se eliminarán $count elementos';
  }

  @override
  String get settingsDeleteHistoryTitle => '¿Eliminar elementos del historial?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'Estos límites eliminarán permanentemente los más antiguos:\n\n$items\n\nEsta acción no se puede deshacer.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count mensajes APRS';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count paquetes';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count imágenes SSTV';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count eventos de comunicación';
  }

  @override
  String get settingsAddAprsRoute => 'Agregar ruta APRS';

  @override
  String get settingsEditAprsRoute => 'Editar ruta APRS';

  @override
  String get settingsName => 'Nombre';

  @override
  String get settingsNameHint => 'ej. Estándar';

  @override
  String get settingsDuplicateRoute => 'Ya existe una ruta con ese nombre.';

  @override
  String get settingsPath => 'Ruta';

  @override
  String get commonError => 'Error';

  @override
  String get commonConnect => 'Conectar';

  @override
  String get commonDisconnect => 'Desconectar';

  @override
  String get commonRename => 'Cambiar nombre';

  @override
  String get commonRemove => 'Quitar';

  @override
  String connectScanError(String error) {
    return 'Error al buscar dispositivos Bluetooth: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'El dispositivo Bluetooth seleccionado no es una radio compatible. Elige otro dispositivo.';

  @override
  String get connectNoRadiosTitle => 'No se encontraron radios';

  @override
  String get connectNoRadiosBody =>
      'No se encontró ningún dispositivo de radio compatible.\n\nAsegúrese de que su radio esté encendida y que el Bluetooth esté activado.';

  @override
  String get connectAllConnectedTitle => 'Todas conectadas';

  @override
  String get connectAllConnectedBody =>
      'Todos los dispositivos de radio detectados ya están conectados.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth no disponible';

  @override
  String get connectBluetoothOffBody =>
      'El Bluetooth no está disponible o está desactivado.\n\nActive el Bluetooth en la configuración de su dispositivo e inténtelo de nuevo.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander no tiene permiso para usar el Bluetooth.\n\nAbra Ajustes, seleccione HTCommander, permita el acceso a Bluetooth e int?ntelo de nuevo.';

  @override
  String get radioConnectionTitle => 'Conexión de radio';

  @override
  String get radioConnectionEmpty =>
      'No se encontraron radios compatibles.\nAsegúrese de que su radio esté encendida y que el Bluetooth esté activado.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Cambiar el nombre de la radio';

  @override
  String get radioRenamePrompt =>
      'Introduzca un nombre personalizado para esta radio:';

  @override
  String get radioRenameHint => 'Deje vacío para usar el nombre predeterminado';

  @override
  String get updateTitle => 'Actualización del software';

  @override
  String get updateChecking => 'Buscando actualizaciones...';

  @override
  String updateVersionAvailable(String version) {
    return 'La versión $version está disponible.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'La versión $version requiere una nueva descarga.';
  }

  @override
  String updateUnsupported(String version) {
    return 'Esta versión ya no es compatible. Actualice a $version.';
  }

  @override
  String get updateUpToDate => 'Está usando la última versión.';

  @override
  String updateCheckFailed(String error) {
    return 'Error al buscar actualizaciones: $error';
  }

  @override
  String get updateDownloading => 'Descargando actualización...';

  @override
  String get updateDownloaded =>
      'Actualización descargada. Lista para instalar.';

  @override
  String updateDownloadFailed(String error) {
    return 'Error en la descarga: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Error en la instalación: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'Si la actualización no se completa, consulte el registro de diagnóstico:\n$path';
  }

  @override
  String get updateInstallRestart => 'Instalar y reiniciar';

  @override
  String get updateCheckAgain => 'Buscar de nuevo';

  @override
  String get regionsTitle => 'Cambiar el nombre de las regiones';

  @override
  String regionsMaxChars(int count) {
    return 'Los nombres de región pueden tener hasta $count caracteres.';
  }

  @override
  String regionLabel(int number) {
    return 'Región $number';
  }

  @override
  String get gpsInfoTitle => 'Información GPS';

  @override
  String get gpsSectionConnection => 'Conexión';

  @override
  String get gpsSectionFix => 'Posición GPS';

  @override
  String get gpsSectionPosition => 'Posición';

  @override
  String get gpsSectionMotion => 'Movimiento';

  @override
  String get gpsSectionTime => 'Hora';

  @override
  String get gpsPortStatus => 'Estado del puerto';

  @override
  String get gpsNotConfigured => 'No configurado';

  @override
  String get gpsOpenReceiving => 'Abierto — recibiendo datos';

  @override
  String get gpsPermDeniedLinux =>
      'Permiso denegado — agregue su usuario al grupo «dialout» (sudo usermod -aG dialout \$USER), luego cierre sesión y vuelva a iniciarla.';

  @override
  String get gpsPermDenied =>
      'Permiso denegado — la aplicación no puede acceder a este puerto.';

  @override
  String get gpsPortError =>
      'Error de puerto — no se puede abrir el puerto serie.';

  @override
  String get gpsFix => 'Posición';

  @override
  String get gpsFixQuality => 'Calidad de la posición';

  @override
  String get gpsSatellites => 'Satélites';

  @override
  String get gpsNoData => 'Sin datos';

  @override
  String get gpsActive => 'Activo';

  @override
  String get gpsNoFix => 'Sin posición';

  @override
  String get gpsQualGps => 'Posición GPS (1)';

  @override
  String get gpsQualDgps => 'Posición DGPS (2)';

  @override
  String get gpsQualInvalid => 'No válida (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (desconocido)';
  }

  @override
  String get gpsLatitude => 'Latitud';

  @override
  String get gpsLatitudeDms => 'Latitud (DMS)';

  @override
  String get gpsLongitude => 'Longitud';

  @override
  String get gpsLongitudeDms => 'Longitud (DMS)';

  @override
  String get gpsAltitude => 'Altitud';

  @override
  String get gpsSpeed => 'Velocidad';

  @override
  String get gpsHeading => 'Rumbo';

  @override
  String get gpsTimeUtc => 'Hora GPS (UTC)';

  @override
  String get gpsDate => 'Fecha GPS';

  @override
  String get gpsLastUpdate => 'Última actualización';

  @override
  String get trustedDevicesTitle => 'Dispositivos de confianza';

  @override
  String get trustedRemoveTitle => 'Quitar dispositivo de confianza';

  @override
  String trustedRemoveMessage(String name) {
    return '¿Quitar «$name» de la lista de dispositivos de confianza de la radio?';
  }

  @override
  String get trustedNoDevices => 'No se encontraron dispositivos de confianza.';

  @override
  String get pfConfigTitle => 'Configurar botones';

  @override
  String get pfSaveToRadio => 'Guardar en la radio';

  @override
  String get pfNoRadio => 'No hay ninguna radio conectada.';

  @override
  String get pfNoButtons =>
      'Esta radio no informa de ningún botón programable.';

  @override
  String get pfIntro =>
      'Elija la acción de cada botón programable para cada tipo de pulsación. Los cambios se escriben en la radio cuando guarda.';

  @override
  String pfButtonLabel(int number) {
    return 'Botón $number';
  }

  @override
  String get pfActionShort => 'Pulsación corta';

  @override
  String get pfActionLong => 'Pulsación larga';

  @override
  String get pfActionVeryLong => 'Pulsación muy larga';

  @override
  String get pfActionVeryVeryLong => 'Pulsación muy muy larga';

  @override
  String get pfActionDouble => 'Doble pulsación';

  @override
  String get pfActionTriple => 'Triple pulsación';

  @override
  String get pfActionRepeat => 'Repetición';

  @override
  String get pfActionPressDown => 'Pulsación mantenida';

  @override
  String get pfActionRelease => 'Liberación';

  @override
  String get pfActionLongRelease => 'Liberación larga';

  @override
  String get pfActionVeryLongRelease => 'Liberación muy larga';

  @override
  String get pfActionVeryVeryLongRelease => 'Liberación muy muy larga';

  @override
  String pfActionUnknown(int action) {
    return 'Acción $action';
  }

  @override
  String get pfEffectDisabled => 'Desactivado';

  @override
  String get pfEffectAlarm => 'Alarma';

  @override
  String get pfEffectAlarmAndMute => 'Alarma y silencio';

  @override
  String get pfEffectToggleOffline => 'Alternar sin conexión';

  @override
  String get pfEffectToggleRadioTx => 'Alternar transmisión de radio';

  @override
  String get pfEffectToggleTxPower => 'Alternar la potencia de transmisión';

  @override
  String get pfEffectToggleFm => 'Alternar la radio FM';

  @override
  String get pfEffectPrevChannel => 'Canal anterior';

  @override
  String get pfEffectNextChannel => 'Canal siguiente';

  @override
  String get pfEffectTCall => 'Tono T (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Región anterior';

  @override
  String get pfEffectNextRegion => 'Región siguiente';

  @override
  String get pfEffectToggleChScan => 'Alternar el escaneo de canales';

  @override
  String get pfEffectMainPtt => 'PTT principal';

  @override
  String get pfEffectSubPtt => 'PTT secundario';

  @override
  String get pfEffectToggleMonitor => 'Alternar el monitoreo';

  @override
  String get pfEffectBtPairing => 'Emparejamiento Bluetooth';

  @override
  String get pfEffectToggleDoubleCh => 'Alternar el canal doble';

  @override
  String get pfEffectToggleAbCh => 'Alternar el canal A/B';

  @override
  String get pfEffectSendLocation => 'Enviar la ubicación';

  @override
  String get pfEffectOneClickLink => 'Enlace con un clic';

  @override
  String get pfEffectVolDown => 'Bajar el volumen';

  @override
  String get pfEffectVolUp => 'Subir el volumen';

  @override
  String get pfEffectToggleMute => 'Alternar el silencio';

  @override
  String pfEffectUnknown(int effect) {
    return 'Desconocido ($effect)';
  }

  @override
  String get importChannelsTitle => 'Importar canales';

  @override
  String importChannelsTitleWith(String name) {
    return 'Importar canales — $name';
  }

  @override
  String get importIntro =>
      'Arrastre un canal desde la izquierda a una posición de la radio, o seleccione un canal y una posición y luego pulse la flecha. Pulse el icono de información para ver los detalles. Los canales solo se escriben en la radio cuando pulsa Aceptar.';

  @override
  String importOkCount(int count) {
    return 'Aceptar ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Importados ($count)';
  }

  @override
  String get importNoChannels => 'No hay canales importados.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Canales de la radio ($count)';
  }

  @override
  String get importNoRadioChannels => 'No hay canales de radio.';

  @override
  String get importMoveTooltip =>
      'Mover el canal seleccionado a la posición seleccionada';

  @override
  String get importCopyAllTooltip =>
      'Copiar todos los canales importados a las posiciones de la radio 1:1';

  @override
  String importChannelShort(int number) {
    return 'Canal $number';
  }

  @override
  String get importClearTooltip => 'Borrar la asignación pendiente';

  @override
  String get importChannelDetails => 'Detalles del canal';

  @override
  String get riTitle => 'Información de la radio';

  @override
  String get riNoRadioConnected => 'No hay ninguna radio conectada';

  @override
  String get riConnectPrompt => 'Conecte una radio para ver su información.';

  @override
  String riRadioFallback(int id) {
    return 'Radio $id';
  }

  @override
  String get riSectionRadio => 'Radio';

  @override
  String get riSectionDeviceInfo => 'Información del dispositivo';

  @override
  String get riSectionDeviceStatus => 'Estado del dispositivo';

  @override
  String get riSectionDeviceSettings => 'Configuración del dispositivo';

  @override
  String get riSectionBss => 'Configuración BSS';

  @override
  String get riSectionPosition => 'Posición';

  @override
  String get riSectionFreqRanges => 'Rangos de frecuencia';

  @override
  String get riName => 'Nombre';

  @override
  String get riStatus => 'Estado';

  @override
  String get riSettingsLabel => 'Configuración';

  @override
  String get riNoData => 'Sin datos';

  @override
  String get riNoGpsData => 'Sin datos GPS';

  @override
  String get riNoGpsLock => 'Sin posición GPS';

  @override
  String get riGpsLocked => 'Posición GPS adquirida';

  @override
  String get riTrue => 'Verdadero';

  @override
  String get riFalse => 'Falso';

  @override
  String get riPresent => 'Presente';

  @override
  String get riNotPresent => 'Ausente';

  @override
  String get riSupported => 'Compatible';

  @override
  String get riNotSupported => 'No compatible';

  @override
  String get riCurrent => 'Actual';

  @override
  String get riOff => 'Desactivado';

  @override
  String riChannelValue(int number) {
    return 'Canal $number';
  }

  @override
  String riSeconds(int count) {
    return '$count segundo(s)';
  }

  @override
  String riMeters(String value) {
    return '$value metros';
  }

  @override
  String riDegrees(String value) {
    return '$value grados';
  }

  @override
  String get riProductId => 'ID de producto';

  @override
  String get riVendorId => 'ID de proveedor';

  @override
  String get riDmrSupport => 'Compatibilidad con DMR';

  @override
  String get riGmrsSupport => 'Compatibilidad con GMRS';

  @override
  String get riHardwareSpeaker => 'Altavoz de hardware';

  @override
  String get riHardwareVersion => 'Versión de hardware';

  @override
  String get riSoftwareVersion => 'Versión de software';

  @override
  String get riRegionCount => 'Número de regiones';

  @override
  String get riMediumPower => 'Potencia media';

  @override
  String get riChannelCount => 'Número de canales';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Meteorología';

  @override
  String riWeatherChannel(int number) {
    return 'Meteorología $number';
  }

  @override
  String get riBroadcastFm => 'Radio FM';

  @override
  String get riRadioLabel => 'Radio';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Número de rangos de frecuencia';

  @override
  String get riPowerOn => 'Encendido';

  @override
  String get riInTx => 'En transmisión';

  @override
  String get riInRx => 'En recepción';

  @override
  String get riDoubleChannelLabel => 'Canal doble';

  @override
  String get riScanning => 'Escaneando';

  @override
  String get riCurrentChannelId => 'ID del canal actual';

  @override
  String get riGpsLockedLabel => 'GPS bloqueado';

  @override
  String get riHfpConnected => 'HFP conectado';

  @override
  String get riAocConnected => 'AOC conectado';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Región actual';

  @override
  String get riAccuracy => 'Precisión';

  @override
  String get riReceivedTime => 'Hora de recepción';

  @override
  String get riGpsTimeLocal => 'Hora GPS local';

  @override
  String get riGpsTimeUtcLabel => 'Hora GPS UTC';

  @override
  String get tabDetach => 'Separar...';

  @override
  String get tabShow => 'Mostrar pestaña';

  @override
  String get tabCustomize => 'Personalizar...';

  @override
  String get menuCustomizeTabs => 'Personalizar pestañas...';

  @override
  String get commonSave => 'Guardar';

  @override
  String get radioReorder => 'Reordenar...';

  @override
  String get radioReorderTitle => 'Reordenar canales';

  @override
  String get radioReorderHint =>
      'Arrastra los controles o usa las flechas para cambiar el orden de los canales.';

  @override
  String get radioReorderChanged =>
      'La lista de canales ha cambiado. Vuelve a abrir el diálogo para intentarlo de nuevo.';

  @override
  String get tabCustomizeTitle => 'Personalizar pestañas';

  @override
  String get tabCustomizeHint =>
      'Marca las pestañas que quieras mostrar y arrastra los controles para cambiar el orden. Algunas pestañas solo aparecen si su función o diseño está disponible.';

  @override
  String get tabCustomizeKeepOne =>
      'Mantén visible al menos una pestaña disponible.';

  @override
  String get tabRestoreDefaults => 'Restaurar valores predeterminados';

  @override
  String get tabClear => 'Borrar';

  @override
  String get tabSaveToFile => 'Guardar en un archivo...';

  @override
  String get commonNoRadioConnected => 'No hay ninguna radio conectada.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Error al abrir el cuadro de diálogo de archivo: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Error al guardar el archivo: $error';
  }

  @override
  String get debugSaveTitle => 'Guardar el registro de depuración';

  @override
  String debugLogSavedTo(String path) {
    return 'Registro de depuración guardado en $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Mostrar las tramas Bluetooth';

  @override
  String get debugLoopbackMode => 'Modo de bucle';

  @override
  String get debugQueryDeviceNames =>
      'Consultar los nombres de los dispositivos';

  @override
  String get debugRawCommand => 'Comando sin procesar...';

  @override
  String get debugAutoScroll => 'Desplazamiento automático';

  @override
  String get debugFirmwareUpdate => 'Actualización de firmware...';

  @override
  String get debugShowBuiltInMenus => 'Mostrar los menús integrados';

  @override
  String get packetsCopyHex => 'Copiar el paquete HEX';

  @override
  String get packetsHexCopied => 'Paquete HEX copiado al portapapeles';

  @override
  String get packetsCopyPackets => 'Copiar paquetes';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquetes copiados al portapapeles',
      one: '1 paquete copiado al portapapeles',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Guardar la captura de paquetes';

  @override
  String get packetsSaved => 'Captura de paquetes guardada';

  @override
  String packetsSavedTo(String path) {
    return 'Captura de paquetes guardada en $path';
  }

  @override
  String get packetsShowDecode => 'Mostrar la decodificación de paquetes';

  @override
  String get packetsEmpty => 'No se han capturado paquetes';

  @override
  String get packetsColTime => 'Hora';

  @override
  String get packetsColChannel => 'Canal';

  @override
  String get packetsColRadio => 'Radio';

  @override
  String get packetsColData => 'Datos';

  @override
  String get commonAdd => 'Agregar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonEditEllipsis => 'Editar...';

  @override
  String get commonAddEllipsis => 'Agregar...';

  @override
  String get commonExportEllipsis => 'Exportar...';

  @override
  String get commonImportEllipsis => 'Importar...';

  @override
  String get contactsTypeGeneric => 'Estaciones genéricas';

  @override
  String get contactsTypeAprs => 'Estaciones APRS';

  @override
  String get contactsTypeTerminal => 'Estaciones Terminal';

  @override
  String get contactsTypeBbs => 'Estaciones BBS';

  @override
  String get contactsTypeWinlink => 'Estaciones Winlink';

  @override
  String get contactsTypeTorrent => 'Estaciones Torrent';

  @override
  String get contactsTypeAgwpe => 'Estaciones AGWPE';

  @override
  String get contactsTypeSms => 'Contactos SMS / teléfono';

  @override
  String get contactsTypeEmail => 'Contactos de correo';

  @override
  String get contactsTypeMeshCore => 'Usuarios MeshCore';

  @override
  String get contactsExists =>
      'Ya existe una estación con este indicativo y tipo';

  @override
  String get contactsRemovePrompt => '¿Quitar la estación seleccionada?';

  @override
  String get contactsNoExport => 'No hay estaciones para exportar';

  @override
  String get contactsExportTitle => 'Exportar estaciones';

  @override
  String get contactsImportTitle => 'Importar estaciones';

  @override
  String contactsExported(int count) {
    return '$count estaciones exportadas';
  }

  @override
  String contactsImported(int count) {
    return '$count estaciones importadas';
  }

  @override
  String get contactsUnableOpen =>
      'No se puede abrir la libreta de direcciones';

  @override
  String get contactsInvalid => 'Libreta de direcciones no válida';

  @override
  String get contactsColCallsign => 'Indicativo';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Nombre';

  @override
  String get contactsColDescription => 'Descripción';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminal - $callsign';
  }

  @override
  String get terminalNoRadio =>
      'No hay ninguna radio disponible para la conexión.';

  @override
  String get terminalShowCallsign => 'Mostrar el indicativo';

  @override
  String get terminalWordWrap => 'Ajuste de línea';

  @override
  String get terminalWaitForConnection => 'Esperar una conexión...';

  @override
  String get terminalConnectLocalBbs => 'Conectar al BBS local';

  @override
  String get terminalWaitingForConnection => 'Esperando una conexión...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Conectado desde $callsign';
  }

  @override
  String get terminalSend => 'Enviar';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Conectado a $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Conectando a $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => 'Indicativo/destino no válido';

  @override
  String get terminalInvalidCallsign => 'Indicativo no válido';

  @override
  String get terminalNotConnected => 'No conectado';

  @override
  String get terminalBusy => 'El terminal ya está en uso';

  @override
  String get terminalXaraRequiresAudio =>
      'Habilite el audio de la radio para usar XARA. XARA no está disponible en la web ni en iOS.';

  @override
  String get terminalXaraNoAnswer =>
      'La conexión XARA falló o agotó el tiempo de espera.';

  @override
  String get terminalXaraLockTimeout =>
      'No se pudo bloquear la radio y sintonizarla en el canal del terminal.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'Se agotó el tiempo de espera para desconectar XARA; se interrumpió el enlace.';

  @override
  String get terminalXaraPathInvalid =>
      'Introduzca hasta dos indicativos de digipeater válidos, separados por comas.';

  @override
  String terminalError(String error) {
    return 'Error: $error';
  }

  @override
  String get terminalBrotli =>
      'Paquete comprimido con Brotli recibido (no compatible)';

  @override
  String get terminalSendFile => 'Enviar archivo...';

  @override
  String get terminalSaveFileTitle => 'Guardar archivo recibido';

  @override
  String get terminalCancelTransfer => 'Cancelar transferencia';

  @override
  String get terminalTransferInProgress =>
      'Ya hay una transferencia de archivos en curso';

  @override
  String terminalSendingFile(String filename) {
    return 'Enviando $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Recibiendo $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'Archivo enviado: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'Archivo recibido: $filename ($bytes bytes)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'Error de transferencia de archivo: $message';
  }

  @override
  String get audioSectionDevices => 'Dispositivos';

  @override
  String get audioRefreshDevices => 'Actualizar la lista de dispositivos';

  @override
  String get audioOutput => 'Salida';

  @override
  String get audioInput => 'Entrada';

  @override
  String get audioVolume => 'Volumen';

  @override
  String get audioSquelch => 'Silenciador';

  @override
  String get audioSectionComputer => 'Aplicación';

  @override
  String get audioApplication => 'Volumen';

  @override
  String get audioMaster => 'Principal';

  @override
  String get audioMicGain => 'Ganancia del micrófono';

  @override
  String get audioMicNotAvailable =>
      'La captura del micrófono no está disponible en esta plataforma.';

  @override
  String get audioMicNotSupported =>
      'La captura del micrófono no es compatible aquí.';

  @override
  String get audioSpectRadio => 'Espectrógrafo de radio';

  @override
  String get audioSpectMic => 'Espectrógrafo del micrófono';

  @override
  String get audioSpectNone => 'Espectrógrafo';

  @override
  String get audioSpectMenuNone => 'Sin espectrógrafo';

  @override
  String audioSignalQuality(String protocol) {
    return 'Calidad de recepción $protocol';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return 'Análisis de la señal $protocol';
  }

  @override
  String get audioDefault => 'Predeterminado';

  @override
  String get audioMute => 'Silenciar';

  @override
  String get audioUnmute => 'Reactivar el sonido';

  @override
  String get audioEnable => 'Activar';

  @override
  String get audioDisable => 'Desactivar';

  @override
  String get audioNa => 'N/D';

  @override
  String get bbsCustomize => 'Personalizar...';

  @override
  String get bbsCustomizeTitle => 'Personalizar BBS';

  @override
  String get bbsCustomizeGeneral => 'General';

  @override
  String get bbsCustomizeGames => 'Juegos';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Mensaje de bienvenida';

  @override
  String get bbsWelcomeMessageHelp =>
      'Se muestra en la parte superior del menú principal del BBS.';

  @override
  String get bbsAnnouncement => 'Anuncio';

  @override
  String get bbsAnnouncementEnable => 'Habilitar anuncio';

  @override
  String get bbsAnnouncementText => 'Texto del anuncio';

  @override
  String get bbsAnnouncementHelp =>
      'Añade una opción [N]ews al menú del BBS que muestra este texto. Se avisa a las estaciones al conectarse.';

  @override
  String get bbsCallsignLookup => 'Búsqueda de indicativos';

  @override
  String get bbsCallsignLookupEnable => 'Habilitar búsqueda de indicativos';

  @override
  String get bbsCallsignLookupHelp =>
      'Las estaciones pueden consultar datos de licencia en la base de datos de indicativos sin conexión con C <indicativo>, si hay una base de datos instalada.';

  @override
  String get bbsUploads => 'Subidas';

  @override
  String get bbsMaxUploadSize => 'Tamaño máximo de subida (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Introduzca un tamaño entre 1 y $max KB';
  }

  @override
  String get bbsUploadsHelp =>
      'Las estaciones suben archivos con YAPP sobre una conexión AX.25 o desde el BBS web.';

  @override
  String get bbsDownloads => 'Descargas';

  @override
  String get bbsDownloadsHelp =>
      'Todos los archivos del área de archivos del BBS se ofrecen para descarga. Añada o elimine archivos para elegir lo que se ofrece.';

  @override
  String get bbsManageFiles => 'Administrar archivos...';

  @override
  String get bbsGamesEnable => 'Habilitar juegos';

  @override
  String get bbsGamesHelp =>
      'Las estaciones listan los juegos con G, inician uno con G <número> y salen con QUIT.';

  @override
  String get bbsGameGuess => 'Adivina el número';

  @override
  String get bbsGameHangman => 'Ahorcado';

  @override
  String get bbsGameMorse => 'Prueba de Morse';

  @override
  String get bbsGameTtt => 'Tres en raya';

  @override
  String get bbsAprsMessagesEnable => 'Habilitar mensajes APRS';

  @override
  String get bbsAprsMessagesHelp =>
      'Las estaciones pueden listar los mensajes APRS escuchados con A, y los dirigidos a ellas con AM.';

  @override
  String get bbsAprsLookupEnable => 'Habilitar búsqueda de estaciones APRS';

  @override
  String get bbsAprsLookupHelp =>
      'Las estaciones pueden ver la última posición, comentario y clima recibidos de una estación APRS con AP <indicativo>.';

  @override
  String get bbsAprsHeardEnable =>
      'Habilitar lista de estaciones APRS escuchadas';

  @override
  String get bbsAprsHeardHelp =>
      'Las estaciones pueden listar las estaciones APRS escuchadas más recientemente con AH.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Pasarela Winlink';

  @override
  String get bbsWinlinkGatewayEnable => 'Actuar como pasarela Winlink';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Las estaciones Winlink que se conectan se retransmiten al CMS de Winlink por Internet con su propio indicativo. Si está desactivado, o si no se puede contactar con el CMS, el correo se intercambia con el buzón local de esta estación.';

  @override
  String get bbsCustomizeAccess => 'Acceso';

  @override
  String get bbsAccessMode => 'Acceso de estaciones';

  @override
  String get bbsAccessOpen =>
      'Abierto a todas las estaciones, excepto las de la lista de denegación';

  @override
  String get bbsAccessAllowListOnly =>
      'Solo las estaciones de la lista de permitidos';

  @override
  String get bbsAccessHelp =>
      'Un indicativo sin SSID (N0CALL) coincide con todos sus SSID; con SSID (N0CALL-7) solo con ese. Se aplica a conexiones de radio y web. Los indicativos web no se verifican.';

  @override
  String get bbsAllowList => 'Lista de permitidos';

  @override
  String get bbsDenyList => 'Lista de denegación';

  @override
  String get bbsAccessCallsign => 'Indicativo';

  @override
  String get bbsAccessAdd => 'Añadir';

  @override
  String get bbsAccessRemove => 'Quitar';

  @override
  String get bbsAccessEmpty => 'Ninguna estación';

  @override
  String get bbsAccessInvalidCallsign => 'Introduzca un indicativo válido';

  @override
  String get bbsHeaderActive => 'BBS - Activo';

  @override
  String get bbsActivate => 'Activar';

  @override
  String get bbsDeactivate => 'Desactivar';

  @override
  String get bbsViewTraffic => 'Ver el tráfico';

  @override
  String get bbsClearTraffic => 'Borrar el tráfico';

  @override
  String get bbsClearStats => 'Borrar las estadísticas';

  @override
  String get bbsColCallSign => 'Indicativo';

  @override
  String get bbsColLastSeen => 'Última actividad';

  @override
  String get bbsColStats => 'Estadísticas';

  @override
  String get bbsTraffic => 'Tráfico';

  @override
  String get bbsJustNow => 'Justo ahora';

  @override
  String get bbsFiles => 'Archivos';

  @override
  String get bbsFilesTitle => 'Archivos del BBS';

  @override
  String get bbsFilesAdd => 'Agregar archivos...';

  @override
  String get bbsFilesOpenFolder => 'Abrir carpeta';

  @override
  String get bbsFilesEmpty =>
      'Aún no hay archivos. Agregue archivos aquí, cópielos en la carpeta o deje que las estaciones los suban.';

  @override
  String get bbsFilesAllowUploads =>
      'Permitir que las estaciones suban archivos al BBS';

  @override
  String get bbsFilesColName => 'Nombre';

  @override
  String get bbsFilesColSize => 'Tamaño';

  @override
  String get bbsFilesColUploader => 'Subido por';

  @override
  String get bbsFilesColDate => 'Fecha';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return 'No se pudo agregar $name.';
  }

  @override
  String get bbsAllSessions => 'Todas las sesiones';

  @override
  String bbsAllSessionsCount(int count) {
    return 'Todas las sesiones ($count activas)';
  }

  @override
  String get bbsSessionEnded => 'finalizada';

  @override
  String get bbsNoActiveSessions => 'No hay sesiones activas';

  @override
  String get bbsSessionPickerTooltip => 'Elegir la sesión a seguir';

  @override
  String get bbsShowSessionTraffic => 'Mostrar tráfico de la sesión';

  @override
  String bbsMinAgo(int n) {
    return 'hace $n min';
  }

  @override
  String bbsHoursAgo(int n) {
    return 'hace $n h';
  }

  @override
  String bbsDaysAgo(int n) {
    return 'hace $n d';
  }

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get torrentAddFile => 'Agregar un archivo';

  @override
  String get torrentShowDetails => 'Mostrar los detalles';

  @override
  String get torrentFileSaved => 'Archivo guardado.';

  @override
  String get torrentFileDataUnavailable =>
      'Error al guardar: datos del archivo no disponibles';

  @override
  String get torrentUnknownError => 'Error desconocido';

  @override
  String get torrentSaveTitle => 'Guardar el archivo torrent';

  @override
  String get torrentNoRadios =>
      'No hay ninguna radio conectada. Conecte una radio primero.';

  @override
  String get torrentMultiRadio =>
      'El modo torrent con varias radios aún no es compatible.';

  @override
  String get torrentDropSingle => 'Suelte un solo archivo.';

  @override
  String get torrentDeletePrompt =>
      '¿Eliminar el archivo torrent seleccionado?';

  @override
  String get torrentPause => 'Pausar';

  @override
  String get torrentShare => 'Compartir';

  @override
  String get torrentRequest => 'Solicitar';

  @override
  String get torrentSaveAs => 'Guardar como...';

  @override
  String get torrentDropToShare => 'Suelte un archivo para compartir';

  @override
  String get torrentNoFiles =>
      'No hay archivos torrent. Agregue o suelte un archivo para compartir.';

  @override
  String get torrentUnknownSource => 'Desconocido';

  @override
  String get torrentColFile => 'Archivo';

  @override
  String get torrentColMode => 'Modo';

  @override
  String get torrentDetailFileName => 'Nombre del archivo';

  @override
  String get torrentDetailSource => 'Origen';

  @override
  String get torrentDetailFileSize => 'Tamaño del archivo';

  @override
  String torrentBytes(int count) {
    return '$count bytes';
  }

  @override
  String get torrentDetailCompression => 'Compresión';

  @override
  String get torrentDetailBlocks => 'Bloques';

  @override
  String get torrentDetailsTitle => 'Detalles del torrent';

  @override
  String get torrentSelectPrompt =>
      'Seleccione un torrent para ver los detalles';

  @override
  String get torrentModePaused => 'En pausa';

  @override
  String get torrentModeSharing => 'Compartiendo';

  @override
  String get torrentModeRequesting => 'Solicitando';

  @override
  String get torrentModeError => 'Error';

  @override
  String get torrentCompUnknown => 'Desconocido';

  @override
  String get mailInbox => 'Bandeja de entrada';

  @override
  String get mailOutbox => 'Bandeja de salida';

  @override
  String get mailDraft => 'Borrador';

  @override
  String get mailSent => 'Enviados';

  @override
  String get mailArchive => 'Archivo';

  @override
  String get mailTrash => 'Papelera';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'Eliminar correo';

  @override
  String get mailMoveToTrashTitle => 'Mover a la papelera';

  @override
  String get mailDeletePermanent =>
      '¿Eliminar permanentemente el correo seleccionado? Esta acción no se puede deshacer.';

  @override
  String get mailMoveToTrashPrompt =>
      '¿Mover el correo seleccionado a la papelera?';

  @override
  String get mailMove => 'Mover';

  @override
  String get mailMoveToMenu => 'Mover a';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes seleccionados',
      one: '1 mensaje seleccionado',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Mover los $count mensajes seleccionados a la papelera?',
      one: '¿Mover el correo seleccionado a la papelera?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Eliminar permanentemente los $count mensajes seleccionados? Esta acción no se puede deshacer.',
      one:
          '¿Eliminar permanentemente el correo seleccionado? Esta acción no se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Mover a $mailbox';
  }

  @override
  String get mailOpen => 'Abrir';

  @override
  String get mailReply => 'Responder';

  @override
  String get mailReplyAll => 'Responder a todos';

  @override
  String get mailForward => 'Reenviar';

  @override
  String get mailShowPreview => 'Mostrar la vista previa';

  @override
  String get mailBackup => 'Copia de seguridad del correo...';

  @override
  String get mailRestore => 'Restaurar el correo...';

  @override
  String get mailShowTraffic => 'Mostrar el tráfico...';

  @override
  String mailBackupFailed(String error) {
    return 'Error en la copia de seguridad: $error';
  }

  @override
  String get mailBackupTitle => 'Copia de seguridad del correo';

  @override
  String get mailBackupSuccess =>
      'Copia de seguridad completada correctamente.';

  @override
  String get mailRestoreTitle => 'Restaurar el correo';

  @override
  String get mailRestoreUnableOpen =>
      'No se puede abrir el archivo de copia de seguridad';

  @override
  String mailRestoreFailed(String error) {
    return 'Error en la restauración: $error';
  }

  @override
  String get mailNew => 'Nuevo';

  @override
  String get mailNewMail => 'Nuevo correo';

  @override
  String get mailColTime => 'Hora';

  @override
  String get mailColTo => 'Para';

  @override
  String get mailColFrom => 'De';

  @override
  String get mailColSubject => 'Asunto';

  @override
  String get mailSelectPreview => 'Seleccione un mensaje para la vista previa';

  @override
  String get commonUnknown => 'Desconocido';

  @override
  String get mapOfflineMode => 'Modo sin conexión';

  @override
  String get mapOfflineMap => 'Mapa sin conexión';

  @override
  String get mapCacheArea => 'Almacenar el área en caché...';

  @override
  String get mapCenterGps => 'Centrar en el GPS';

  @override
  String get mapShowTracks => 'Mostrar trazas APRS';

  @override
  String get mapShowAprsRf => 'Mostrar APRS-RF';

  @override
  String get mapShowMarkers => 'Mostrar los marcadores';

  @override
  String get mapShowAirplanes => 'Mostrar los aviones';

  @override
  String get mapLargeMarkers => 'Marcadores grandes';

  @override
  String get mapShowAprsSymbols => 'Mostrar símbolos APRS';

  @override
  String get mapShowWinlinkGateways => 'Mostrar pasarelas Winlink';

  @override
  String get mapShowMeshCore => 'Mostrar estaciones MeshCore';

  @override
  String get meshTypeCompanion => 'Complementaria';

  @override
  String get meshTypeRepeater => 'Repetidor';

  @override
  String get meshTypeRoom => 'Servidor de sala';

  @override
  String get meshTypeSensor => 'Sensor';

  @override
  String get winlinkGatewayFrequencies => 'Frecuencias';

  @override
  String get mapShowContactsOnly => 'Mostrar solo los contactos';

  @override
  String get mapFilterAll => 'Todo';

  @override
  String get mapFilterLast30 => 'Últimos 30 minutos';

  @override
  String get mapFilterLastHour => 'Última hora';

  @override
  String get mapFilterLast6 => 'Últimas 6 horas';

  @override
  String get mapFilterLast12 => 'Últimas 12 horas';

  @override
  String get mapFilterLast24 => 'Últimas 24 horas';

  @override
  String get mapCacheTitle => 'Almacenar el área del mapa en caché';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return '¿Descargar $count teselas para los niveles de zoom $minZoom–$maxZoom?\n\nEsto almacenará el área seleccionada en caché para su uso sin conexión.';
  }

  @override
  String get mapDownloadingTitle => 'Descargando teselas';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total teselas';
  }

  @override
  String get mapDragToSelect =>
      'Arrastre para seleccionar el área que se va a almacenar en caché';

  @override
  String get mapMeasureTool => 'Medir distancia';

  @override
  String get mapStationMessage => 'Enviar mensaje';

  @override
  String get mapStationCenter => 'Acercar a la estación';

  @override
  String get mapStationAddContact => 'Añadir contacto';

  @override
  String get mapStationAddWinlink => 'Añadir Winlink';

  @override
  String get mapStationsHere => 'Estaciones aquí';

  @override
  String get mapWinlinkSyncMail => 'Sincronizar correo';

  @override
  String get mapWinlinkSyncUnavailable =>
      'Ninguna radio libre puede alcanzar esta pasarela o ya hay una sincronizaci?n de correo en curso';

  @override
  String get mapWinlinkChooseFrequency => 'Frecuencia y protocolo';

  @override
  String get mapWinlinkChooseRadio => 'Radio';

  @override
  String get aprsNoChannel =>
      'No hay ninguna radio con un canal APRS disponible';

  @override
  String get aprsNoLoadedChannels =>
      'No hay ninguna radio con canales cargados disponible';

  @override
  String get aprsDetails => 'Detalles...';

  @override
  String get aprsShowLocation => 'Mostrar la ubicación...';

  @override
  String get aprsSetReceiver => 'Establecer como destinatario';

  @override
  String get aprsCopyMessage => 'Copiar el mensaje';

  @override
  String get aprsCopyCallsign => 'Copiar el indicativo';

  @override
  String get callsignLookup => 'Buscar...';

  @override
  String get aprsCopyChannel => 'Copiar el canal';

  @override
  String get aprsClearTitle => 'Borrar los mensajes APRS';

  @override
  String get aprsClearPrompt =>
      '¿Borrar todos los mensajes APRS? Esto también elimina todos los marcadores APRS del mapa. Esta acción no se puede deshacer.';

  @override
  String get aprsClearContactPrompt =>
      '¿Borrar todos los mensajes con este contacto? Esta acción no se puede deshacer.';

  @override
  String get aprsShowAll => 'Mostrar telemetría';

  @override
  String get aprsShowAprsIs => 'Mostrar APRS-IS';

  @override
  String get aprsMessengerMode => 'Modo mensajería';

  @override
  String get aprsAllMessages => 'Todos los mensajes APRS';

  @override
  String get aprsAddContact => 'Añadir contacto...';

  @override
  String get aprsNoConversations => 'Aún no hay conversaciones';

  @override
  String get aprsSelectConversation => 'Seleccionar una conversación';

  @override
  String get aprsSendSms => 'Enviar un mensaje SMS...';

  @override
  String get aprsWeatherReport => 'Informe meteorológico...';

  @override
  String get aprsBeaconSettingsMenu => 'Configuración de baliza...';

  @override
  String get aprsSoftwareBeaconMenu => 'Baliza de software...';

  @override
  String get softwareBeaconTitle => 'Baliza de software';

  @override
  String get softwareBeaconIntro =>
      'La baliza de software transmite periódicamente tu posición o estado APRS en el canal \"APRS\" usando tu indicativo. Se envía por Internet (APRS-IS) cuando está configurado, y también por la radio seleccionada cuando se elige una.';

  @override
  String get softwareBeaconSymbol => 'Símbolo APRS';

  @override
  String get softwareBeaconMessage => 'Mensaje';

  @override
  String get softwareBeaconMessageHint => 'Texto de estado opcional';

  @override
  String get softwareBeaconIncludeLocation => 'Incluir mi ubicación';

  @override
  String get softwareBeaconRadio => 'Radio preferida';

  @override
  String get softwareBeaconInternetOnly => 'Solo Internet';

  @override
  String get softwareBeaconNoCallsign =>
      'Configura tu indicativo en Ajustes antes de usar la baliza de software.';

  @override
  String get softwareBeaconManual => 'Manual';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'La baliza de software está activa, intervalo: $interval. Haz clic para ver las opciones.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'La baliza de software está en modo manual. Haz clic para ver las opciones.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Enviar baliza ahora';

  @override
  String get aprsSoftwareBeaconSent => 'Baliza enviada.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Baliza no enviada. Configura tu indicativo e incluye tu ubicación o un mensaje.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Baliza no enviada. Aún no hay una posición disponible. Configura una fuente de ubicación (manual, dispositivo, GPS o GPS de la radio) o añade un mensaje de baliza.';

  @override
  String get softwareBeaconSmartHint =>
      'Envía una baliza adicional entre las balizas por intervalo cuando te mueves una distancia significativa o cambias de dirección.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'Digipeater APRS';

  @override
  String get digipeaterIntro =>
      'El digipeater retransmite los paquetes APRS aptos que escucha en el canal APRS. Cuando está activado, la radio seleccionada se bloquea en el canal APRS.';

  @override
  String get digipeaterEnable => 'Activar digipeater';

  @override
  String get digipeaterRadio => 'Radio';

  @override
  String get digipeaterHandleWideN => 'Repetir paquetes WIDEn-N';

  @override
  String get digipeaterFillIn => 'Solo relleno (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'Insertar mi indicativo en la ruta';

  @override
  String get digipeaterMaxHops => 'Saltos máx.';

  @override
  String get digipeaterDedupSeconds => 'Ventana anti-duplicados (s)';

  @override
  String get digipeaterAliases => 'Alias personalizados';

  @override
  String get digipeaterAliasesHint => 'p. ej. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'Uno o más alias no son indicativos válidos.';

  @override
  String get digipeaterNoCallsign =>
      'Configura tu indicativo en Ajustes antes de usar el digipeater.';

  @override
  String get digipeaterNoAprsChannel =>
      'La radio seleccionada no tiene canal APRS. Configura uno para activar el digipeater.';

  @override
  String get aprsDropShare => 'Suelte para compartir este canal';

  @override
  String get aprsBeaconWarning =>
      'La difusión de baliza está activada en el canal actual, lo cual no se recomienda.';

  @override
  String aprsBeaconActive(String interval) {
    return 'La baliza de radio está activa, intervalo: $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Configuración de baliza';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count segundos';
  }

  @override
  String get aprsIntervalMinute => '1 minuto';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get aprsMissingChannel =>
      'No hay ningún canal «APRS» configurado en la radio conectada. Agregue un canal APRS para enviar y recibir mensajes APRS.';

  @override
  String aprsMissingRoute(String route) {
    return 'La ruta APRS «$route» de este contacto ya no existe. Los mensajes se enviarán sin ruta de digipetidor hasta que actualice el contacto.';
  }

  @override
  String get aprsSetup => 'Configurar';

  @override
  String get aprsTypeMessage => 'Escriba un mensaje...';

  @override
  String get commonYes => 'Sí';

  @override
  String get commonNo => 'No';

  @override
  String get commonSend => 'Enviar';

  @override
  String commonSavedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Error al cargar la imagen: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Error al guardar la imagen: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'Error al codificar el audio SSTV: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Error al cargar el audio: $error';
  }

  @override
  String get commsUnsupportedWav => 'Archivo WAV no compatible o vacío.';

  @override
  String get commsSstvWebUnavailable =>
      'La grabación/transmisión de imágenes SSTV no está disponible en la web.';

  @override
  String get commsNoRadioVoice =>
      'No hay ninguna radio conectada para la transmisión de voz.';

  @override
  String get commsSelectImageTitle => 'Seleccionar una imagen para SSTV';

  @override
  String get commsSelectWavTitle => 'Seleccionar un archivo de audio WAV';

  @override
  String get commsRecordingWebUnavailable =>
      'La reproducción de grabaciones desde archivos no está disponible en la web.';

  @override
  String get commsFileNoLongerExists => 'El archivo ya no existe.';

  @override
  String get commsSaveAsTitle => 'Guardar como';

  @override
  String get commsExportCsv => 'Guardar como CSV...';

  @override
  String get commsExportTxt => 'Guardar como TXT...';

  @override
  String get commsSearchHistory => 'Buscar en el historial...';

  @override
  String get commsSearchTitle => 'Buscar en el historial';

  @override
  String get commsSearchHint => 'Buscar texto, indicativos o canales';

  @override
  String get commsSearchTypeAll => 'Todos los tipos';

  @override
  String get commsSearchTypeSpeech => 'Voz';

  @override
  String get commsSearchTypeMessages => 'Mensajes de texto';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Grabaciones';

  @override
  String get commsSearchTypePictures => 'Im?genes';

  @override
  String get commsSearchTypeOther => 'Otros';

  @override
  String get commsSearchDirectionAll => 'Recibidos y enviados';

  @override
  String get commsSearchDirectionReceived => 'Recibidos';

  @override
  String get commsSearchDirectionSent => 'Enviados';

  @override
  String get commsSearchAnyDate => 'Cualquier fecha';

  @override
  String get commsSearchClearDates => 'Borrar fechas';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coincidencias',
      one: '1 coincidencia',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados en esta p?gina',
      one: '1 resultado en esta p?gina',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'No hay registros coincidentes';

  @override
  String get commsSearchSaveResults => 'Guardar resultados';

  @override
  String commsSearchExportLimited(int count) {
    return 'Solo se guardaron los $count registros coincidentes m?s recientes.';
  }

  @override
  String get commsNoMessagesToSave => 'No hay mensajes para guardar';

  @override
  String get commsTransmitDisabledAprs =>
      'La transmisión está desactivada cuando el VFO A está ajustado al canal APRS.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Siguiendo un satélite APRS. Use la pestaña APRS para transmitir.';

  @override
  String get commsWaitTransmission =>
      'Espere a que finalice la transmisión en curso.';

  @override
  String get commsConnectRadioChat =>
      'Conecte una radio antes de enviar un mensaje de chat.';

  @override
  String get commsEnableAudioMode =>
      'Active el audio (el botón Activar) antes de enviar en este modo.';

  @override
  String get commsMicNotSupported =>
      'La captura del micrófono no es compatible con esta plataforma.';

  @override
  String get commsConnectRadioPtt =>
      'Conecte una radio antes de usar la función push-to-talk.';

  @override
  String get commsEnableAudioPtt =>
      'Active el audio (el botón Activar) antes de usar la función push-to-talk.';

  @override
  String get commsSwitchChatShare =>
      'Cambie al modo Chat para compartir un canal.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Chat';

  @override
  String get commsModeSpeak => 'Hablar';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Baliza Morse…';

  @override
  String get morseBeaconTitle => 'Baliza Morse';

  @override
  String get morseBeaconInterval => 'Intervalo (minutos)';

  @override
  String get morseBeaconClear => 'Tiempo mínimo con el canal libre (segundos)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Velocidad: $wpm ppm';
  }

  @override
  String get morseBeaconListen => 'Escuchar';

  @override
  String get morseBeaconStart => 'Iniciar baliza';

  @override
  String morseBeaconNext(String time) {
    return 'Próximo envío en $time';
  }

  @override
  String get morseBeaconWaiting => 'Esperando a que el canal esté libre';

  @override
  String get morseBeaconSending => 'Enviando';

  @override
  String get morseBeaconSendNow => 'Enviar ahora';

  @override
  String get morseBeaconPreviewFailed =>
      'No se pudo reproducir la vista previa en Morse.';

  @override
  String get morseBeaconUnavailable =>
      'Selecciona un canal FM con transmisión habilitada en una radio conectada con el audio activo.';

  @override
  String get morseBeaconFailed =>
      'La transmisión se detuvo o falló. Vuelve a iniciar la baliza para reintentar.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Grabar audio';

  @override
  String get commsSendImage => 'Enviar una imagen...';

  @override
  String get commsSendAudio => 'Enviar audio...';

  @override
  String get commsPttReleaseSettings => 'Configuración de liberación de PTT...';

  @override
  String get commsClearHistory => 'Borrar el historial';

  @override
  String get commsShowImage => 'Mostrar la imagen...';

  @override
  String get commsPlayRecording => 'Reproducir la grabación...';

  @override
  String get commsSaveAsMenu => 'Guardar como...';

  @override
  String get commsShowLocation => 'Mostrar la ubicación';

  @override
  String get commsClearHistoryPrompt =>
      '¿Seguro que desea borrar el historial de voz?';

  @override
  String get commsAudioMuted => 'El audio está silenciado.';

  @override
  String get commsUnmute => 'Reactivar el sonido';

  @override
  String get commsDeemphasisWarning =>
      'El de-énfasis del canal VFO A está activado y degradará las transferencias de datos.';

  @override
  String get commsAudioRelay => 'Relé de audio';

  @override
  String get commsAudioRelayWarning =>
      'Active el relé de audio para grabar la voz recibida y enviar la grabación almacenada inmediatamente después de que termine la recepción, para realizar la función de relé de eco. Generalmente se usa para el reenvío desde puntos altos o entre dos lugares sin conexión directa mediante un tercero. Si se activa en una estación repetidora general, provocará confusión en las comunicaciones.';

  @override
  String get commsAudioRelayEnable => 'Activar';

  @override
  String get commsAudioRelayEnabledBanner =>
      'El relé de audio está activado. La radio retransmite todo lo que recibe.';

  @override
  String get commsAudioRelayDisable => 'Desactivar';

  @override
  String get commsPttTransmitting => 'Transmitiendo';

  @override
  String get commsPttHold => 'PTT - Mantenga pulsado para transmitir';

  @override
  String get commsDtmfHint => 'Introduzca dígitos DTMF (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Información del canal';

  @override
  String get commsAllStarNodeTitle => 'Nodo AllStarLink';

  @override
  String get commsAllStarNodeStart => 'Iniciar nodo';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Configura el número de nodo y la contraseña de AllStarLink en Ajustes → AllStarLink antes de alojar un nodo.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return '¿Alojar el nodo AllStarLink $node? Esta radio retransmitirá todo el audio de la red a RF. Eres el operador de control y responsable de todas las transmisiones.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'Alojando el nodo AllStarLink ($count conectados)';
  }

  @override
  String get mailComposeNewTitle => 'Nuevo mensaje';

  @override
  String get mailComposeEditTitle => 'Editar mensaje';

  @override
  String get mailDiscardChanges => '¿Descartar los cambios de este mensaje?';

  @override
  String get mailDiscardMessage => '¿Descartar este mensaje?';

  @override
  String get mailDiscard => 'Descartar';

  @override
  String get mailAddCc => 'Agregar CC';

  @override
  String get mailCc => 'CC';

  @override
  String get mailRemoveCc => 'Quitar CC';

  @override
  String get mailAddContact => 'Añadir desde contactos';

  @override
  String get mailContactsTitle => 'Contactos';

  @override
  String get mailNoContacts => 'No se encontraron contactos';

  @override
  String get mailAddToContacts => 'Añadir a contactos';

  @override
  String get mailMessageLabel => 'Mensaje';

  @override
  String get mailSaveDraft => 'Guardar borrador';

  @override
  String get mailAttachmentsLabel => 'Archivos adjuntos';

  @override
  String get mailAddAttachment => 'Agregar adjunto';

  @override
  String get mailRemoveAttachment => 'Quitar adjunto';

  @override
  String get mailSaveAttachment => 'Guardar adjunto';

  @override
  String get mailAttachmentDropHint =>
      'Arrastra y suelta archivos aquí para adjuntar';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'No se pudo leer el archivo: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return 'Guardado «$name»';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Los adjuntos grandes ($size) pueden tardar mucho en enviarse por radio.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Número de teléfono';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Operación';

  @override
  String get smsOpSendPhone => 'Enviar un mensaje a un número de teléfono';

  @override
  String get smsOpSendAlias => 'Enviar un mensaje a un alias';

  @override
  String get smsOpCreateAlias => 'Crear un alias';

  @override
  String get smsOpRemoveAlias => 'Eliminar un alias';

  @override
  String get smsOpCheckMissed => 'Comprobar mensajes perdidos';

  @override
  String get smsOpDeleteMissed => 'Eliminar mensajes perdidos';

  @override
  String get smsHelpSendPhone =>
      'Introduzca el número de teléfono de destino y su mensaje. Los números tienen 10 dígitos en EE. UU., Canadá y Puerto Rico, 11 en Australia y 12 en el Reino Unido, sin el 1 inicial.';

  @override
  String get smsHelpSendAlias =>
      'Introduzca un alias que haya creado antes y su mensaje.';

  @override
  String get smsHelpCreateAlias =>
      'Cree un alias corto para un número de teléfono para no tener que escribirlo cada vez. Use un número de 10 dígitos sin el 1 inicial (Reino Unido: 12 dígitos).';

  @override
  String get smsHelpRemoveAlias =>
      'Elimine un alias que haya creado antes. El número de teléfono debe coincidir con el usado al crearlo.';

  @override
  String get smsHelpCheckMissed =>
      'Pida a la puerta de enlace que reenvíe los mensajes que pueda haber perdido. No se necesita ninguna otra entrada.';

  @override
  String get smsHelpDeleteMissed =>
      'Elimine todos los mensajes perdidos en cola para su indicativo, incluidos todos los SSID. Esto no se puede deshacer.';

  @override
  String get smsIntro =>
      'Puede enviar mensajes SMS a teléfonos en Estados Unidos, Puerto Rico, Canadá, Australia y el Reino Unido, siempre que el número ya haya aceptado el servicio. Puede registrarse en: ';

  @override
  String get locationTitle => 'Ubicación';

  @override
  String get beaconIntro =>
      'Modifique cómo la radio difunde información sobre sí misma, incluida la posición, el voltaje y un mensaje personalizado. Otras estaciones cercanas podrán ver esta información.';

  @override
  String beaconRadio(String name) {
    return 'Radio: $name';
  }

  @override
  String get beaconSection => 'Baliza';

  @override
  String get beaconPacketFormat => 'Formato de paquete';

  @override
  String get beaconInterval => 'Intervalo de baliza';

  @override
  String get beaconAprsCallsign => 'Indicativo APRS';

  @override
  String get beaconCallsignHint => 'Indicativo - ID de estación';

  @override
  String get beaconCallsignInvalid =>
      'Introduzca un indicativo y un ID de estación válidos (ej. W1AW-5)';

  @override
  String get beaconAprsMessage => 'Mensaje APRS';

  @override
  String get beaconAprsPath => 'Ruta APRS';

  @override
  String get beaconAprsPathInvalid =>
      'Introduzca una o dos estaciones válidas separadas por una coma (ej. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Compartir la ubicación';

  @override
  String get beaconSendVoltage => 'Enviar el voltaje';

  @override
  String get beaconAllowPositionCheck => 'Permitir la verificación de posición';

  @override
  String get beaconSmartBeacon => 'Baliza inteligente';

  @override
  String get beaconChannelCurrent => 'Actual (no recomendado)';

  @override
  String beaconEverySeconds(int n) {
    return 'Cada $n segundos';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Cada $n minutos';
  }

  @override
  String get xaraSettingsTitle => 'Configuración de XARA';

  @override
  String get xaraSettingsKeyUp => 'Silencio previo a la transmisión (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Silencio antes de cada ráfaga para que la radio pueda comenzar a transmitir y se abra el silenciador de la estación remota.';

  @override
  String get xaraSettingsLatency => 'Latencia de transmisión (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Retardo desde que se entrega el audio a la radio hasta que la estación remota lo oye. No incluya el silencio previo a la transmisión; XARA lo añade automáticamente. Una latencia demasiado baja puede hacer que se pierdan respuestas.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Predeterminado: $value ms. Rango: 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Introduzca un número entero entre 0 y 5000.';

  @override
  String get xaraSettingsLinkWarning =>
      'Estos ajustes se aplican a todas las radios XARA. Al guardar cambios en los tiempos, se desconectan todos los enlaces XARA activos.';

  @override
  String get xaraSettingsRestoreDefaults => 'Restaurar valores predeterminados';

  @override
  String get xaraSettingsSave => 'Guardar';

  @override
  String get data2gSettingsTitle => 'Configuración de Data2G FM';

  @override
  String get data2gSettingsLatencyHelp =>
      'Retardo desde que se entrega el audio a la radio hasta que la estación remota lo oye. No incluya el silencio previo a la transmisión; Data2G lo añade automáticamente. Una latencia demasiado baja puede hacer que se pierdan respuestas.';

  @override
  String get data2gSettingsApplyNote =>
      'Esta configuración se aplica a todas las radios Data2G FM y surte efecto de inmediato, sin interrumpir un enlace activo.';

  @override
  String get assConnectTerminal => 'Conectar a la estación Terminal';

  @override
  String get assConnectBbs => 'Conectar a la estación BBS';

  @override
  String get assConnectWinlink => 'Conectar a la pasarela Winlink';

  @override
  String get assConnectStation => 'Conectar a la estación';

  @override
  String get assNew => 'Nuevo…';

  @override
  String get attSelectFile => 'Seleccionar un archivo para compartir';

  @override
  String get attCompressing => 'Comprimiendo...';

  @override
  String get attTitle => 'Agregar un archivo torrent';

  @override
  String get attSelect => 'Seleccionar...';

  @override
  String get attDescriptionOptional => 'Descripción (opcional)';

  @override
  String get stationTitleVoice => 'Estación de voz';

  @override
  String get stationTitleAprs => 'Estación APRS';

  @override
  String get stationTitleTerminal => 'Estación terminal';

  @override
  String get stationTitleWinlink => 'Pasarela Winlink';

  @override
  String get stationTitleGeneric => 'Estación';

  @override
  String get stationTitleSms => 'Contacto SMS / teléfono';

  @override
  String get stationTitleEmail => 'Contacto de correo';

  @override
  String get stationPhoneNumber => 'Número de teléfono';

  @override
  String get stationEmail => 'Dirección de correo';

  @override
  String get stationInvalidEmail => 'Dirección de correo no válida';

  @override
  String get contactAvatarCustomize => 'Personalizar avatar';

  @override
  String get contactAvatarChooseLogo => 'Elegir logotipo...';

  @override
  String get contactAvatarChooseImage => 'Elegir imagen...';

  @override
  String get contactAvatarPaste => 'Pegar';

  @override
  String get contactAvatarReset => 'Restablecer predeterminado';

  @override
  String get contactAvatarCropTitle => 'Recortar imagen';

  @override
  String get contactAvatarImageError => 'No se puede cargar la imagen';

  @override
  String get stationTypeOptionVoice => 'Estación de voz / genérica';

  @override
  String get stationTypeLabel => 'Tipo de estación';

  @override
  String get stationAprsRoute => 'Ruta APRS';

  @override
  String get stationUseAuth => 'Usar la autenticación de mensajes';

  @override
  String get stationAuthPassword => 'Contraseña de autenticación';

  @override
  String get stationPasswordRequired => 'Contraseña requerida';

  @override
  String get stationTerminalProtocol => 'Protocolo terminal';

  @override
  String get stationAx25Destination => 'Destino AX.25 (ej. CALL-1)';

  @override
  String get stationAx25Invalid => 'Dirección AX.25 no válida';

  @override
  String get stationAx25Path => 'Ruta de digipeater (ej. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid =>
      'Ruta de digipeater no válida (máx. 8 saltos)';

  @override
  String get stationModem => 'Módem';

  @override
  String get apdTitle => 'Detalles del paquete APRS';

  @override
  String get apdCopyAll => 'Copiar todo';

  @override
  String get apdCopyValue => 'Copiar el valor';

  @override
  String get apdValueCopied => 'Valor copiado';

  @override
  String get apdAllValuesCopied => 'Todos los valores copiados';

  @override
  String get apdNoDetails => 'No hay detalles disponibles.';

  @override
  String get apdShowLocation => 'Mostrar la ubicación...';

  @override
  String get acfgTitle => 'Configurar el canal APRS';

  @override
  String get acfgIntro =>
      'La frecuencia APRS varía según la región del mundo. Use este sitio para encontrar la frecuencia adecuada para configurar el canal APRS.';

  @override
  String get acfgConfiguration => 'Configuración APRS';

  @override
  String get acfgFrequency => 'Frecuencia';

  @override
  String get acfgFrequencyHint => '144.39 en Norteamérica\n144.80 en Europa';

  @override
  String get acfgChannelOverwritten => 'El canal seleccionado se sobrescribirá';

  @override
  String get sstvSendTitle => 'Enviar una imagen SSTV';

  @override
  String sstvSendTitleNamed(String name) {
    return 'Enviar una imagen SSTV - $name';
  }

  @override
  String get sstvMode => 'Modo:';

  @override
  String get sstvDragCrop => 'Arrastra la foto para ajustar el recorte.';

  @override
  String get sstvDragText =>
      'Toca el texto para seleccionarlo o arrástralo para moverlo.';

  @override
  String get sstvAddText => 'Añadir texto';

  @override
  String get sstvOverlayText => 'Texto superpuesto';

  @override
  String get sstvFont => 'Fuente';

  @override
  String get sstvFontSans => 'Sin serifas';

  @override
  String get sstvFontSerif => 'Con serifas';

  @override
  String get sstvFontMono => 'Monoespaciada';

  @override
  String get sstvFontSize => 'Tamaño de fuente';

  @override
  String get sstvTextColor => 'Color del texto';

  @override
  String get sstvBackgroundColor => 'Color de fondo';

  @override
  String get sstvBackgroundOpacity => 'Opacidad del fondo';

  @override
  String get sstvRenderFailed =>
      'No se pudo preparar la imagen. Inténtalo de nuevo.';

  @override
  String sstvTransmitTime(String time) {
    return 'Tiempo de transmisión: ~$time';
  }

  @override
  String get msgdTitle => 'Detalles del mensaje';

  @override
  String get msgdFieldType => 'Tipo';

  @override
  String get msgdFieldDirection => 'Dirección';

  @override
  String get msgdFieldTime => 'Hora';

  @override
  String get msgdFieldSource => 'Origen';

  @override
  String get msgdFieldReceiver => 'Destinatario';

  @override
  String get msgdFieldDuration => 'Duración';

  @override
  String get msgdFieldLatitude => 'Latitud';

  @override
  String get msgdFieldLongitude => 'Longitud';

  @override
  String get msgdFieldMessage => 'Mensaje';

  @override
  String get msgdFieldFile => 'Archivo';

  @override
  String get msgdDirReceived => 'Recibido';

  @override
  String get msgdDirSent => 'Enviado';

  @override
  String get msgdTypeVoice => 'Voz';

  @override
  String get msgdTypeVoiceClip => 'Clip de voz';

  @override
  String get msgdTypeRecording => 'Grabación';

  @override
  String get msgdTypeSstvPicture => 'Imagen SSTV';

  @override
  String get msgdTypeIdentification => 'Identificación';

  @override
  String get msgdTypeChatMessage => 'Mensaje de chat';

  @override
  String get msgdTypeAx25Packet => 'Paquete AX.25';

  @override
  String get rpbFailedToLoad => 'Error al cargar la grabación.';

  @override
  String get ivwFailedToLoad => 'Error al cargar la imagen.';

  @override
  String get rawTitle => 'Comando de radio sin procesar';

  @override
  String get rawCommand => 'Comando';

  @override
  String get rawHexPayload => 'Carga útil HEX (opcional)';

  @override
  String get rawResponse => 'Respuesta';

  @override
  String get identTitle => 'Configuración de liberación de PTT';

  @override
  String get identDescription =>
      'Si está activado, envía su indicativo o su información de ubicación cada vez que suelta el PTT en el canal en el que está transmitiendo.';

  @override
  String get identCallsignHint => 'Introducir el indicativo - ID de estación';

  @override
  String get identCallsignDisplayNote =>
      'El indicativo introducido aquí se muestra en la pantalla de la radio.';

  @override
  String get identSendCallsign => 'Enviar el indicativo';

  @override
  String get identSendPosition => 'Enviar la posición';

  @override
  String get commonOn => 'Activado';

  @override
  String get commonOff => 'Desactivado';

  @override
  String get commonNone => 'Ninguno';

  @override
  String chChannelNumber(int n) {
    return 'Canal $n';
  }

  @override
  String chChShort(int n) {
    return 'Canal $n';
  }

  @override
  String get chMoreSettings => 'Más ajustes';

  @override
  String get chMore => 'Más';

  @override
  String get chChannelNameHint => 'Nombre del canal';

  @override
  String get chFrequencyMhz => 'Frecuencia (MHz)';

  @override
  String get chReceiveMhz => 'Recepción (MHz)';

  @override
  String get chTransmitMhz => 'Transmisión (MHz)';

  @override
  String get chMode => 'Modo';

  @override
  String get chPower => 'Potencia';

  @override
  String get chBandwidth => 'Ancho de banda';

  @override
  String get chReceiveTone => 'Tono de recepción (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Tono de transmisión (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Desactivar la transmisión';

  @override
  String get chMute => 'Silenciar';

  @override
  String get chScan => 'Escaneo';

  @override
  String get chTalkAround => 'Modo directo';

  @override
  String get chDeemphasis => 'Desénfasis';

  @override
  String get chPowerHigh => 'Alta';

  @override
  String get chPowerMedium => 'Media';

  @override
  String get chPowerLow => 'Baja';

  @override
  String get chBandwidthWide => '25 KHz ancho';

  @override
  String get chBandwidthNarrow => '12.5 KHz estrecho';

  @override
  String get channelImportFetching =>
      'Obteniendo el canal desde la página web…';

  @override
  String get channelImportUnsupportedSite =>
      'Este sitio web no es compatible con la importación de canales.';

  @override
  String get channelImportFetchFailed => 'No se pudo descargar la página web.';

  @override
  String get channelImportParseFailed =>
      'No se encontraron detalles del canal en esa página.';

  @override
  String get chClearTitle => 'Borrar el canal';

  @override
  String chClearConfirm(int n) {
    return '¿Borrar el canal $n?\n\nEsto elimina la frecuencia, el nombre y la configuración de esta posición en la radio.';
  }

  @override
  String get cdRxFrequency => 'Frecuencia RX';

  @override
  String get cdTxFrequency => 'Frecuencia TX';

  @override
  String get cdRxModulation => 'Modulación RX';

  @override
  String get cdTxModulation => 'Modulación TX';

  @override
  String get cdRxTone => 'Tono RX';

  @override
  String get cdTxTone => 'Tono TX';

  @override
  String get cdTxDisabled => 'Transmisión desactivada';

  @override
  String get cdTalkAround => 'Modo directo';

  @override
  String get cdEmpty => '(vacío)';

  @override
  String get cdBandwidthWide => '25 kHz (ancho)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (estrecho)';

  @override
  String get gpsDetailsTitle => 'Detalles GPS';

  @override
  String get gpsDisabled => 'GPS desactivado';

  @override
  String get gpsLock => 'Bloqueo GPS';

  @override
  String get gpsNoLock => 'Sin bloqueo GPS';

  @override
  String get mdbgTitle => 'Tráfico Winlink';

  @override
  String get mdbgNoTraffic => 'No hay tráfico por el momento.';

  @override
  String get fwTitle => 'Actualización del firmware de la radio';

  @override
  String get fwPendingUpdatePrompt =>
      'Esta radio ya tiene pendiente otra imagen de firmware. ¿Desea descartar esa actualización y transferir la imagen seleccionada? Mantenga la radio encendida y desactive el Bluetooth de los teléfonos cercanos durante la actualización.';

  @override
  String get fwPendingKeep => 'Conservar actualización pendiente';

  @override
  String get fwPendingReplace => 'Descartar y reemplazar';

  @override
  String get fwPendingPreserved =>
      'Se conservó la actualización de firmware pendiente. No se transfirió ninguna imagen de reemplazo.';

  @override
  String get fwStatusInitial =>
      'Busque una actualización de firmware en línea o cargue un archivo de firmware desde el disco.';

  @override
  String get fwErrNotConnected => 'La radio no está conectada.';

  @override
  String get fwErrNoDeviceInfo =>
      'La información del dispositivo de radio aún no está disponible.';

  @override
  String get fwStatusChecking => 'Buscando una actualización de firmware…';

  @override
  String get fwErrNoServerInfo =>
      'El servidor del proveedor no devolvió información sobre el firmware.';

  @override
  String fwUpdateAvailable(String version) {
    return 'Hay una actualización de firmware disponible $version. Consulte las notas de la versión a continuación y luego descargue para actualizar.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Error al buscar la actualización: $error';
  }

  @override
  String get fwPickTitle => 'Seleccionar un archivo de firmware';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '$name cargado: $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'No se puede cargar el archivo de firmware: $error';
  }

  @override
  String get fwSaveTitle => 'Guardar el archivo de firmware';

  @override
  String fwSavedTo(String path) {
    return 'Firmware guardado en $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'No se puede guardar el archivo de firmware: $error';
  }

  @override
  String get fwStatusDownloading => 'Descargando y ensamblando el firmware…';

  @override
  String get fwProgressStarting => 'Iniciando…';

  @override
  String fwReady(String size, String md5) {
    return 'Firmware listo: $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Error en la descarga: $error';
  }

  @override
  String get fwStatusWriting =>
      'Escribiendo el firmware en la radio. No la apague.';

  @override
  String get fwProgressTransferring => 'Transfiriendo…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Error al transferir el firmware: $error';
  }

  @override
  String get fwStatusRebooting => 'La radio se está reiniciando. Reconectando…';

  @override
  String get fwProgressWaitingRestart =>
      'Esperando a que la radio se reinicie…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Error al reconectar tras el reinicio: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'No se puede reconectar con la radio tras su reinicio. El firmware se transfirió pero no se confirmó. Reconéctese manualmente e inténtelo de nuevo.';

  @override
  String get fwStatusFinalising => 'Finalizando la actualización…';

  @override
  String get fwProgressConfirming => 'Confirmando…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Error al confirmar la actualización: $error';
  }

  @override
  String get fwStatusComplete =>
      '¡Actualización de firmware completada! La radio ahora ejecuta el nuevo firmware.';

  @override
  String get fwProgressDownloadPatch => 'Descargando el parche';

  @override
  String get fwProgressDownloadBase => 'Descargando la imagen base';

  @override
  String get fwProgressAssemble => 'Ensamblando el firmware';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Transfiriendo ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Firmware actual: $version';
  }

  @override
  String get fwErrGeneric => 'Se ha producido un error.';

  @override
  String get fwIdleDisclosure =>
      'La verificación en línea contacta con el servidor del proveedor de la radio (rpc.benshikj.com) y solo envía el identificador de producto de su radio. No se envía nada hasta que pulsa Buscar una actualización.';

  @override
  String get fwWhatsNew => 'Novedades';

  @override
  String get fwConfirmWarning =>
      'Advertencia: mantenga la radio encendida, cargada y dentro del alcance de Bluetooth durante todo el proceso. La radio se reiniciará en algún momento. Interrumpir la actualización puede requerir una recuperación manual.';

  @override
  String get fwFromFile => 'Desde un archivo…';

  @override
  String get fwCheckForUpdate => 'Buscar una actualización';

  @override
  String get fwDownload => 'Descargar';

  @override
  String get fwSave => 'Guardar…';

  @override
  String get fwFlashNow => 'Grabar ahora';

  @override
  String get fwRetry => 'Reintentar';

  @override
  String get wxTitle => 'Solicitar un boletín meteorológico';

  @override
  String get wxIntro => 'Solicite un boletín meteorológico mediante APRS. ';

  @override
  String get wxLocation => 'Ubicación';

  @override
  String get wxLocationHelper =>
      'Ciudad/estado de EE. UU. o código postal de EE. UU., o coordenadas 41.123/-121.334';

  @override
  String get wxTime => 'Momento';

  @override
  String get wxReport => 'Informe';

  @override
  String get wxToday => 'Hoy';

  @override
  String get wxTonight => 'Esta noche';

  @override
  String get wxTomorrow => 'Mañana';

  @override
  String get wxTomorrowNight => 'Mañana por la noche';

  @override
  String get wxMonday => 'Lunes';

  @override
  String get wxMondayNight => 'Lunes por la noche';

  @override
  String get wxTuesday => 'Martes';

  @override
  String get wxTuesdayNight => 'Martes por la noche';

  @override
  String get wxWednesday => 'Miércoles';

  @override
  String get wxWednesdayNight => 'Miércoles por la noche';

  @override
  String get wxThursday => 'Jueves';

  @override
  String get wxThursdayNight => 'Jueves por la noche';

  @override
  String get wxFriday => 'Viernes';

  @override
  String get wxFridayNight => 'Viernes por la noche';

  @override
  String get wxSaturday => 'Sábado';

  @override
  String get wxSaturdayNight => 'Sábado por la noche';

  @override
  String get wxSunday => 'Domingo';

  @override
  String get wxSundayNight => 'Domingo por la noche';

  @override
  String get wxReportBrief => 'Breve, Pronóstico corto, solo EE. UU.';

  @override
  String get wxReportFull => 'Completo, Pronóstico más detallado, solo EE. UU.';

  @override
  String get wxReportCurrent =>
      'Actual, Estación NWS más cercana, solo EE. UU.';

  @override
  String get wxReportMetar => 'METAR, Estación OACI en formato METAR';

  @override
  String get wxReportCwop => 'CWOP, Estación CWOP más cercana';

  @override
  String get cslViewCallsign => 'Buscar indicativo...';

  @override
  String get cslAddContact => 'Añadir como contacto';

  @override
  String get cslTitle => 'Búsqueda de indicativo';

  @override
  String cslLookingUp(String callsign) {
    return 'Buscando $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'No se encontró ningún registro para $callsign.';
  }

  @override
  String get cslNoDatabase =>
      'No hay ninguna base de datos de indicativos instalada. Descárguela en Ajustes para habilitar las búsquedas sin conexión.';

  @override
  String get cslUnsupported =>
      'La búsqueda de indicativos sin conexión no está disponible en esta plataforma.';

  @override
  String get cslFieldCallsign => 'Indicativo';

  @override
  String get cslFieldName => 'Nombre';

  @override
  String get cslFieldClass => 'Clase de licencia';

  @override
  String get cslFieldStatus => 'Estado';

  @override
  String get cslFieldLocation => 'Ubicación';

  @override
  String get cslFieldExpires => 'Caduca';

  @override
  String get cslFieldCountry => 'País';

  @override
  String get cslFieldContinent => 'Continente';

  @override
  String get cslFieldQualifications => 'Cualificaciones';

  @override
  String get cslUsDetails => 'Detalles de licencia de EE. UU.';

  @override
  String get cslCaDetails => 'Detalles de licencia de Canadá';

  @override
  String get cslSourceUs => 'Estados Unidos (FCC)';

  @override
  String get cslSourceCanada => 'Canadá (ISED)';

  @override
  String get cslSectionTitle => 'Base de datos de indicativos';

  @override
  String get cslButtonDatabases => 'Bases de datos';

  @override
  String get cslButtonLookup => 'Buscar';

  @override
  String get cslSectionIntro =>
      'Búsqueda sin conexión de indicativos de radioaficionados de EE. UU. con datos de la base de datos de licencias de la FCC.';

  @override
  String get cslNotInstalled => 'No instalada';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Descargar';

  @override
  String get cslUpdate => 'Buscar actualización';

  @override
  String get cslDelete => 'Eliminar';

  @override
  String cslDownloading(String percent) {
    return 'Descargando $percent %';
  }

  @override
  String get cslInstalling => 'Instalando...';

  @override
  String get cslUpToDate => 'La base de datos de indicativos está actualizada.';

  @override
  String get cslUpToDateButton => 'Actualizado';

  @override
  String cslDownloadFailed(String error) {
    return 'Error al descargar: $error';
  }

  @override
  String get cslDeleteTitle => 'Eliminar la base de datos de indicativos';

  @override
  String get cslDeleteMessage =>
      '¿Eliminar la base de datos de indicativos descargada? Podrá descargarla de nuevo más tarde.';

  @override
  String get cslAutoUpdateWifi => 'Actualización automática por Wi-Fi';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Mantén actualizadas automáticamente las bases de datos instaladas, solo por Wi-Fi o conexiones por cable, para evitar cargos de datos móviles.';

  @override
  String get settingsWinlinkGatewayDbTitle =>
      'Directorio de pasarelas sin conexión';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Descarga una pequeña lista sin conexión de pasarelas Winlink para encontrar estaciones cercanas y sus frecuencias en el mapa.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Instalado: $version ($count pasarelas)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'No instalado';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Descargar';

  @override
  String get settingsWinlinkGatewayDbUpdated =>
      'Directorio de pasarelas actualizado.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Ya está actualizado.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Error de descarga: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto =>
      'Mantener actualizado automáticamente';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Actualizar en segundo plano por Wi-Fi o conexión por cable.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'El paquete de datos no se ha transmitido después de $seconds segundos. Es posible que el canal esté ocupado. Esto suele ocurrir cuando el squelch está demasiado bajo (por ejemplo, 0), de modo que la radio nunca detecta un canal libre. Intente subir el nivel de squelch.';
  }

  @override
  String get tabMessaging => 'Mensajería';

  @override
  String get meshAllMessages => 'Todos los mensajes MeshCore';

  @override
  String get meshConnectionMenu => 'Conexión MeshCore...';

  @override
  String get meshConnectionTitle => 'Conexión MeshCore';

  @override
  String get meshUser => 'Usuario MeshCore';

  @override
  String get meshGroup => 'Grupo';

  @override
  String get meshAddGroupTitle => 'Añadir grupo MeshCore';

  @override
  String get meshName => 'Nombre';

  @override
  String get meshPublicKey => 'Clave pública';

  @override
  String get meshPublicKeyHint => '64 dígitos hexadecimales';

  @override
  String get meshKnownUsers => 'Usuarios conocidos por la radio MeshCore';

  @override
  String get meshInvalidPublicKey =>
      'Introduzca una clave pública de 64 dígitos hexadecimales.';

  @override
  String get meshInvalidName => 'Introduzca un nombre.';

  @override
  String get meshGroupType => 'Tipo de grupo';

  @override
  String get meshGroupPublic => 'Público';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Privado';

  @override
  String get meshGroupPublicHelp =>
      'El canal público conocido. Cualquiera puede leerlo.';

  @override
  String get meshGroupHashtagHelp =>
      'Cifrado en el aire, pero cualquiera que conozca o adivine el nombre puede leerlo.';

  @override
  String get meshGroupPrivateHelp =>
      'Solo quienes tienen la clave secreta pueden leerlo. Comparta la clave en privado.';

  @override
  String get meshDefaultFloodScope =>
      'Ámbito de difusión predeterminado del dispositivo';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Establece la región predeterminada de difusión de la radio para anuncios y mensajes directos difundidos. Déjelo vacío para enviar sin ámbito.';

  @override
  String get meshRegionNameHint => 'Nombre de región, p. ej., #pt-lisboa';

  @override
  String get meshRegionScope => 'Ámbito de difusión';

  @override
  String get meshScopeDefault =>
      'Usar el ámbito predeterminado del dispositivo';

  @override
  String get meshScopeRegion => 'Región';

  @override
  String get meshScopeUnscoped => 'Sin ámbito';

  @override
  String get meshRegionScopeHelp =>
      'Un mensaje con ámbito solo se entrega a repetidores y destinatarios que reconocen esta región. Use el mismo nombre de región que los demás participantes.';

  @override
  String get meshScopeNameRequired => 'Introduzca un nombre de región.';

  @override
  String get meshSecret => 'Clave secreta';

  @override
  String get meshSecretHint => '32 dígitos hexadecimales';

  @override
  String get meshInvalidSecret =>
      'Introduzca una clave secreta de 32 dígitos hexadecimales.';

  @override
  String get meshGenerate => 'Generar';

  @override
  String get meshScan => 'Buscar';

  @override
  String get meshScanning => 'Buscando...';

  @override
  String get meshNoDevices =>
      'No se encontraron dispositivos MeshCore. Asegúrese de que la radio complementaria esté encendida y no esté conectada a otro teléfono u ordenador.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Se muestra en la pantalla del dispositivo, o 123456 si no tiene pantalla';

  @override
  String get meshPinSystemPrompt =>
      'La primera vez que se conecte, el sistema le pedirá el PIN que muestra el dispositivo MeshCore (123456 si no tiene pantalla).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'Puerto serie';

  @override
  String get meshNoSerialPorts =>
      'No se encontraron puertos serie. Conecte el dispositivo MeshCore con un cable USB.';

  @override
  String get meshUsbHelp =>
      'Requiere el firmware complementario MeshCore para USB.';

  @override
  String get meshHost => 'Nombre de host o dirección IP';

  @override
  String get meshTcpPort => 'Puerto';

  @override
  String get meshInvalidHost =>
      'Introduzca un nombre de host o una dirección IP válidos.';

  @override
  String get meshInvalidPort => 'Introduzca un puerto entre 1 y 65535.';

  @override
  String get meshWifiHelp =>
      'Requiere el firmware complementario MeshCore para Wi-Fi. El puerto predeterminado es 5000.';

  @override
  String get meshForgetPairing => 'Olvidar emparejamiento';

  @override
  String get meshSendAdvert => 'Enviar anuncio';

  @override
  String get meshRefresh => 'Actualizar';

  @override
  String get meshAutoConnect => 'Reconectar automáticamente al iniciar';

  @override
  String get meshStatusDisconnected => 'Desconectado';

  @override
  String get meshStatusPairing => 'Emparejando...';

  @override
  String get meshStatusConnecting => 'Conectando...';

  @override
  String get meshStatusSyncing => 'Sincronizando...';

  @override
  String get meshStatusConnected => 'Conectado';

  @override
  String get meshStatusError => 'Error de conexión';

  @override
  String get meshDevice => 'Dispositivo';

  @override
  String get meshFirmware => 'Firmware';

  @override
  String get meshRadio => 'Radio';

  @override
  String get meshBattery => 'Batería';

  @override
  String get meshCopyPublicKey => 'Copiar clave pública';

  @override
  String get meshNotConnected => 'MeshCore no está conectado.';

  @override
  String get meshTypeMessage => 'Escriba un mensaje MeshCore...';

  @override
  String get meshInsertEmoji => 'Insertar emoji';

  @override
  String get meshEmojiSmileys => 'Caritas';

  @override
  String get meshEmojiNature => 'Naturaleza';

  @override
  String get meshEmojiObjects => 'Objetos';

  @override
  String get meshEmojiSymbols => 'Símbolos';

  @override
  String meshBytesLeft(int count) {
    return 'Quedan $count bytes';
  }

  @override
  String get meshResend => 'Reenviar';

  @override
  String get meshRemoveGroup => 'Quitar grupo de la radio';

  @override
  String get meshDirect => 'Directo';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saltos',
      one: '1 salto',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'La radio seleccionada ha cambiado. Inténtalo de nuevo.';

  @override
  String get meshErrorInvalidChannelIndex =>
      'El índice del canal no es válido.';

  @override
  String get meshErrorNotPaired => 'El dispositivo no está emparejado.';

  @override
  String get meshErrorMessageNotRetryable =>
      'Este mensaje no se puede volver a enviar ahora.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Se agotó el tiempo de espera para que el host aceptara el mensaje.';

  @override
  String get meshAdvertSent => 'Anuncio enviado.';

  @override
  String get meshPairingForgotten =>
      'Emparejamiento eliminado. Introduzca el PIN en la próxima conexión.';

  @override
  String get meshClearPrompt =>
      '¿Borrar todos los mensajes MeshCore? Esta acción no se puede deshacer.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return '¿Quitar el grupo «$name» de la radio MeshCore? Su historial de mensajes se conserva.';
  }

  @override
  String get meshDetailsTitle => 'Detalles del mensaje MeshCore';

  @override
  String get meshDetailType => 'Tipo';

  @override
  String get meshDirectMessage => 'Mensaje directo';

  @override
  String get meshGroupMessage => 'Mensaje de grupo';

  @override
  String get meshDetailConversation => 'Conversación';

  @override
  String get meshDetailFrom => 'De';

  @override
  String get meshDetailTo => 'Para';

  @override
  String get meshDetailKeyPrefix => 'Prefijo de clave';

  @override
  String get meshDetailTime => 'Hora';

  @override
  String get meshDetailSenderTime => 'Hora del remitente';

  @override
  String get meshDetailRoute => 'Ruta';

  @override
  String get meshDetailRegionScope => 'Ámbito de región';

  @override
  String get meshRegionScopeUnknown =>
      'Desconocido (no se recibió el paquete coincidente)';

  @override
  String get meshRegionUnscoped => 'Sin ámbito';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Con ámbito (región desconocida; etiqueta $code)';
  }

  @override
  String get meshDetailDelivery => 'Entrega';

  @override
  String get meshDetailLength => 'Longitud';

  @override
  String meshDetailBytes(int count) {
    return '$count bytes';
  }

  @override
  String get meshDetailMessage => 'Mensaje';

  @override
  String get meshUnverified => 'no verificado';

  @override
  String get meshDeliveryPending => 'Pendiente';

  @override
  String get meshDeliverySent => 'Enviado';

  @override
  String get meshDeliveryDelivered => 'Entregado';

  @override
  String get meshDeliveryFailed => 'Fallido';

  @override
  String get meshDeliveryReceived => 'Recibido';

  @override
  String get vfoDialogTitle => 'Modo de frecuencia';

  @override
  String get vfoDialogChannelMode => 'Modo de canal';

  @override
  String get vfoDialogFrequency => 'Frecuencia (MHz)';

  @override
  String get vfoDialogModulation => 'Modulación';

  @override
  String get vfoDialogBandwidth => 'Ancho de banda';

  @override
  String get vfoDialogStep => 'Paso';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Permitido: $ranges';
  }

  @override
  String get vfoDialogOutOfRange => 'Fuera del rango permitido de la radio';

  @override
  String get vfoDialogTune => 'Sintonizar';

  @override
  String get vfoDialogExit => 'Salir del modo de frecuencia';

  @override
  String get vfoDialogStepDown => 'Bajar un paso';

  @override
  String get vfoDialogStepUp => 'Subir un paso';

  @override
  String get vfoDialogSavedHeader => 'Frecuencias guardadas';

  @override
  String get vfoDialogSaveTooltip => 'Guardar frecuencia actual';

  @override
  String get vfoDialogNoSaved => 'No hay frecuencias guardadas';

  @override
  String get vfoDialogNameTitle => 'Nombre de la frecuencia';

  @override
  String get rpbSearchProgress => 'Buscando en RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'Error al buscar en RepeaterBook: $details';
  }

  @override
  String get rpbNoResults =>
      'No se encontraron repetidores abiertos y activos para esa búsqueda.';

  @override
  String get rpbSearchButton => 'Buscar';

  @override
  String get rpbChooseArea => 'Pulsa Buscar para elegir una zona.';

  @override
  String get rpbSearchListHint => 'Busca para ver la lista de repetidores.';

  @override
  String get rpbSearchMapHint => 'Busca para ver las estaciones en el mapa.';

  @override
  String get rpbToggleMap => 'Mostrar estaciones en el mapa';

  @override
  String get rpbToggleList => 'Mostrar canales importados';

  @override
  String get rpbCourtesy => 'Datos proporcionados por RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Escribir en la radio ($count)';
  }

  @override
  String get rpbConnectRadioHelp => 'Conecta una radio para programar canales.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign =>
      'Asignar el repetidor seleccionado a la posición elegida';

  @override
  String get rpbSearchTitle => 'Buscar en RepeaterBook';

  @override
  String get rpbCountry => 'País';

  @override
  String get rpbCountryName => 'Nombre del país';

  @override
  String get rpbCountryExample => 'p. ej., Suiza';

  @override
  String get rpbStateProvince => 'Estado / provincia';

  @override
  String get rpbStateExample => 'p. ej., Virginia o VA';

  @override
  String get rpbCityOptional => 'Ciudad (opcional)';

  @override
  String get rpbEnterCountry => 'Introduce un país.';

  @override
  String get rpbEnterStateOrCity =>
      'Introduce un estado/provincia o una ciudad.';

  @override
  String get rpbOtherCountry => 'Otro';

  @override
  String get rpbRepeater => 'Repetidor';

  @override
  String get rpbDragToRadioChannel =>
      'Arrastra un repetidor a un canal de radio para prepararlo.';

  @override
  String get vfoDialogNameLabel => 'Nombre';

  @override
  String get vfoDialogDeleteTitle => 'Eliminar frecuencia';

  @override
  String vfoDialogDeleteMessage(String name) {
    return '¿Quitar \"$name\" de tus frecuencias guardadas?';
  }

  @override
  String get vfoDialogWide => 'Ancho';

  @override
  String get vfoDialogNarrow => 'Estrecho';

  @override
  String get webBbsUpload => 'Subir archivo';

  @override
  String get webBbsFontSize => 'Tamaño de letra';

  @override
  String get webBbsFontSmall => 'P';

  @override
  String get webBbsFontMedium => 'M';

  @override
  String get webBbsFontLarge => 'G';

  @override
  String get webBbsCommand => 'Escribe un comando y pulsa Intro';

  @override
  String get webBbsLogin => 'Conectar a la BBS';

  @override
  String get webBbsUseLight => 'Cambiar al tema claro';

  @override
  String get webBbsUseDark => 'Cambiar al tema oscuro';

  @override
  String get webBbsInvalidCallsign =>
      'Introduce un indicativo válido, p. ej., W1AW o VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Conectado como $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size bytes';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'El archivo $file es demasiado grande ($size, límite $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return 'Subiendo $file ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'No se pudo subir el archivo (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'No se pudo subir el archivo';

  @override
  String get webBbsConfirmClear => '¿Borrar todo el texto de la terminal?';

  @override
  String get webLoginTitle => 'Acceso remoto a HTCommander';

  @override
  String get webLoginPrompt =>
      'Introduce la contraseña de acceso web configurada en Ajustes.';

  @override
  String get webLoginSubmit => 'Iniciar sesión';

  @override
  String get webLoginHttpsOnly =>
      'Usa la dirección HTTPS para iniciar sesión. Esta conexión no está cifrada.';

  @override
  String get webLoginBusy =>
      'El servicio de inicio de sesión está ocupado. Inténtalo más tarde.';

  @override
  String get webLoginRateLimited =>
      'Demasiados intentos de inicio de sesión. Inténtalo más tarde.';

  @override
  String get webLoginWrongPassword =>
      'Contraseña incorrecta. Inténtalo de nuevo.';

  @override
  String get webLoginSessionsFull =>
      'Se alcanzó el límite de sesiones remotas. Inténtalo más tarde.';

  @override
  String get rpbErrorMissingToken =>
      'Introduce un token de la API de RepeaterBook en Ajustes.';

  @override
  String get rpbErrorTimeout =>
      'La solicitud a RepeaterBook agotó el tiempo de espera. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get rpbErrorTooLarge =>
      'La respuesta de RepeaterBook era demasiado grande. Acota la búsqueda.';

  @override
  String get rpbErrorNetwork => 'No se pudo conectar con RepeaterBook.';

  @override
  String get rpbErrorRateLimited =>
      'Demasiadas solicitudes a RepeaterBook. Inténtalo más tarde.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook rechazó el token de la API. Comprueba los ajustes.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook devolvió HTTP $code.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'No se pudo leer la respuesta de RepeaterBook.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'El canal de Winlink \"$channel\" no está disponible en la radio.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'El indicativo no es válido para esta sesión AX.25.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'La radio se desconectó. La sesión de Winlink ha terminado.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'Error al enviar por TCP: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'Error al conectar por TCP: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'Error al recibir por TCP: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Error de sesión de Winlink: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'El servidor cerró la conexión repetidamente antes de iniciar la sesión de Winlink. Inténtalo más tarde.';

  @override
  String get winlinkErrorMailTooLarge =>
      'El correo de Winlink recibido supera el límite de tamaño.';

  @override
  String get winlinkErrorChecksum =>
      'No se pudo verificar la suma de comprobación del correo de Winlink.';

  @override
  String get winlinkErrorMailDecode =>
      'No se pudo decodificar el correo de Winlink.';

  @override
  String get meshErrorSaveConversation =>
      'No se pudo guardar el estado de visualización de la conversación.';

  @override
  String get meshErrorRemoveGroup => 'La radio no eliminó el grupo.';

  @override
  String get meshErrorPathFirmware =>
      'Las rutas de varios bytes requieren la versión 10 del firmware o posterior.';

  @override
  String get meshErrorContactMissing =>
      'El contacto no existe o no se puede identificar de forma única.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'No se pudo guardar el mensaje: $details';
  }

  @override
  String get tabTimeline => 'Cronología';

  @override
  String get timelineRowConversations => 'Conversaciones';

  @override
  String get timelineRowTelemetry => 'Telemetría';

  @override
  String get timelineRowDirectMessages => 'Mensajes directos';

  @override
  String get timelineRowUnknownChannel => 'Sin canal';

  @override
  String get timelineZoomIn => 'Acercar';

  @override
  String get timelineZoomOut => 'Alejar';

  @override
  String get timelineNow => 'Ahora';

  @override
  String get timelineFitAll => 'Mostrar todo el historial';

  @override
  String get timelineRefresh => 'Actualizar';

  @override
  String get timelineExpandAll => 'Expandir todo';

  @override
  String get timelineCollapseAll => 'Contraer todo';

  @override
  String get timelineUnavailable =>
      'La cronología necesita la base de datos de actividad, que no está disponible aquí.';

  @override
  String get timelineLoading => 'Indexando el historial de actividad…';

  @override
  String get timelineEmpty =>
      'Aún no hay actividad registrada. El tráfico de Comms, APRS y MeshCore aparecerá aquí a medida que se reciba.';

  @override
  String get timelineNoTracks =>
      'Todas las pistas están ocultas. Use el menú para mostrar una pista.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eventos',
      one: '1 evento',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Reproducir';

  @override
  String get timelinePause => 'Pausa';

  @override
  String get timelineRecordingMissing =>
      'El archivo de grabación ya no está disponible.';

  @override
  String get timelineViewPicture => 'Ver imagen';

  @override
  String get timelineSent => 'Enviado';

  @override
  String get timelineReceived => 'Recibido';

  @override
  String get timelineZoomToEvent => 'Acercar al evento';

  @override
  String get timelineFrom => 'De';

  @override
  String get timelineTo => 'Para';

  @override
  String get timelineChannel => 'Canal';

  @override
  String get timelineDuration => 'Duración';

  @override
  String get timelineKindMessage => 'Mensaje';

  @override
  String get timelineKindBulletin => 'Boletín';

  @override
  String get timelineKindAnnouncement => 'Anuncio';

  @override
  String get timelineKindTelemetry => 'Telemetría';

  @override
  String get timelineKindGroup => 'Mensaje de canal';

  @override
  String get timelineKindDirect => 'Mensaje directo';

  @override
  String timelineShowTrack(String track) {
    return 'Mostrar todos los eventos de $track';
  }

  @override
  String timelineError(String details) {
    return 'No se pudo cargar la cronología: $details';
  }
}
