import 'dart:async';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'constants.dart';
import 'storage.dart';

typedef ReverbEventHandler = void Function(String event, Map<String, dynamic> data);

/// Satu koneksi websocket ke Laravel Reverb (protokol Pusher) yang dipakai
/// bersama semua fitur: Chat Publik (`private-public-chat`), Workspace
/// (`private-workspace.{id}`, `private-announcements`), dst.
///
/// Konfigurasi diambil dari `GET /api/realtime/config`, otorisasi channel
/// privat lewat `POST /api/broadcasting/auth` dengan token Sanctum.
/// Koneksi dibuka saat ada pendengar pertama dan ditutup saat pendengar
/// terakhir berhenti. Gagal tersambung tidak dianggap error: fitur tetap
/// memakai polling.
class ReverbClient {
  ReverbClient._();
  static final ReverbClient instance = ReverbClient._();

  PusherChannelsClient? _client;
  StreamSubscription? _lifecycleSub;
  StreamSubscription? _establishedSub;
  bool _connecting = false;
  bool _connected = false;
  int _generation = 0;

  Map<String, dynamic>? _config;
  bool _configChecked = false;
  String? _token;

  final Map<String, _ChannelEntry> _channels = {};

  /// Mulai mendengarkan channel privat [channel] (tanpa awalan `private-`).
  /// [onLive] dipanggil saat langganan channel ini aktif / terputus.
  ReverbListener listen(String channel, {required ReverbEventHandler onEvent, ValueChanged<bool>? onLive}) {
    final listener = ReverbListener._(this, 'private-$channel', onEvent, onLive);
    final entry = _channels.putIfAbsent(listener.channelName, () => _ChannelEntry());
    entry.listeners.add(listener);
    if (_client != null) {
      _attach(listener.channelName, entry);
    } else {
      _connect();
    }
    return listener;
  }

  void _remove(ReverbListener listener) {
    final entry = _channels[listener.channelName];
    if (entry == null) return;
    entry.listeners.remove(listener);
    if (entry.listeners.isEmpty) {
      entry.detach();
      _channels.remove(listener.channelName);
    }
    if (_channels.isEmpty) _disconnect();
  }

  Future<void> _connect() async {
    if (_connecting || _client != null) return;
    _connecting = true;
    final generation = _generation;
    try {
      if (!_configChecked) {
        final response = await ApiClient.instance.get(ApiConstants.realtimeConfig);
        final realtime = response.data is Map ? response.data['realtime'] : null;
        _config = realtime is Map ? Map<String, dynamic>.from(realtime) : null;
        _configChecked = true;
      }
      _token = await AppStorage.getToken();
      final cfg = _config;
      // Dibatalkan (logout / tidak ada pendengar lagi) selagi menunggu.
      if (generation != _generation || _channels.isEmpty) return;
      if (cfg == null || cfg['driver'] != 'reverb' || _token == null || _token!.isEmpty) return;

      final secure = cfg['scheme'] == 'https';
      final client = PusherChannelsClient.websocket(
        options: PusherChannelsOptions.fromHost(
          scheme: secure ? 'wss' : 'ws',
          host: cfg['host'].toString(),
          port: (cfg['port'] as num?)?.toInt() ?? (secure ? 443 : 80),
          key: cfg['key'].toString(),
          shouldSupplyMetadataQueries: true,
          metadata: PusherChannelsOptionsMetadata.byDefault(),
        ),
        // Coba sambung ulang terus (dengan jeda); polling menutup celahnya.
        connectionErrorHandler: (error, trace, refresh) => refresh(),
        minimumReconnectDelayDuration: const Duration(seconds: 3),
      );
      _client = client;

      _establishedSub = client.onConnectionEstablished.listen((_) {
        _connected = true;
        for (final e in List.of(_channels.values)) {
          e.channel?.subscribeIfNotUnsubscribed();
        }
      });
      _lifecycleSub = client.lifecycleStream.listen((state) {
        if (state != PusherChannelsClientLifeCycleState.establishedConnection) {
          _connected = false;
          for (final e in List.of(_channels.values)) {
            e.setLive(false);
          }
        }
      });

      _channels.forEach(_attach);
      unawaited(client.connect());
    } catch (e) {
      debugPrint('Realtime tidak tersedia, memakai polling: $e');
    } finally {
      _connecting = false;
    }
  }

  void _attach(String name, _ChannelEntry entry) {
    final client = _client;
    if (client == null || entry.channel != null) return;
    final channel = client.privateChannel(
      name,
      forceCreateNewInstance: true,
      authorizationDelegate: EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
        authorizationEndpoint: Uri.parse('${ApiConstants.baseUrl}${ApiConstants.broadcastingAuth}'),
        headers: {'Authorization': 'Bearer $_token', 'Accept': 'application/json'},
      ),
    );
    entry.channel = channel;
    entry.subs
      ..add(channel.bindToAll().listen((e) {
        // Event internal protokol (pusher:..., pusher_internal:...) tidak diteruskan.
        if (e.name.startsWith('pusher')) return;
        final data = e.tryGetDataAsMap() ?? const <String, dynamic>{};
        for (final l in List.of(entry.listeners)) {
          l._onEvent(e.name, data);
        }
      }))
      ..add(channel.whenSubscriptionSucceeded().listen((_) => entry.setLive(true)))
      ..add(channel.onSubscriptionError().listen((_) => entry.setLive(false)));
    if (_connected) channel.subscribeIfNotUnsubscribed();
  }

  void _disconnect() {
    _generation++;
    for (final e in List.of(_channels.values)) {
      e.detach();
    }
    _establishedSub?.cancel();
    _lifecycleSub?.cancel();
    _establishedSub = null;
    _lifecycleSub = null;
    _client?.dispose();
    _client = null;
    _connected = false;
    _connecting = false;
  }

  /// Akun berganti (login/logout): tutup koneksi, baca ulang konfigurasi dan token.
  /// Pendengar yang masih ada tetap terdaftar dan tersambung lagi dengan token baru.
  void resetSession() {
    _disconnect();
    _config = null;
    _configChecked = false;
    _token = null;
    if (_channels.isNotEmpty) _connect();
  }
}

class _ChannelEntry {
  final Set<ReverbListener> listeners = {};
  final List<StreamSubscription> subs = [];
  PrivateChannel? channel;
  bool live = false;

  void setLive(bool value) {
    if (live == value) return;
    live = value;
    for (final l in List.of(listeners)) {
      l._onLive?.call(value);
    }
  }

  void detach() {
    for (final s in subs) {
      s.cancel();
    }
    subs.clear();
    channel?.unsubscribe();
    channel = null;
    setLive(false);
  }
}

/// Satu pendengar channel. Panggil [cancel] saat tidak dipakai lagi.
class ReverbListener {
  ReverbListener._(this._owner, this.channelName, this._onEvent, this._onLive);

  final ReverbClient _owner;
  final String channelName;
  final ReverbEventHandler _onEvent;
  final ValueChanged<bool>? _onLive;
  bool _cancelled = false;

  /// Langganan channel ini sedang aktif (event realtime akan diterima).
  bool get isLive => !_cancelled && (_owner._channels[channelName]?.live ?? false);

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _owner._remove(this);
  }
}
