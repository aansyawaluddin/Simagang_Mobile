import 'dart:async';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:flutter/foundation.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import '../../../core/storage.dart';

/// Koneksi websocket ke Laravel Reverb (protokol Pusher) untuk channel privat
/// `public-chat`. Event dari backend (`App\Events\PublicChatEvent`):
///  - `message.created` `{ message }`, atau `{ id }` bila pesannya terlalu besar
///  - `pins.changed`    `{}` (sinyal untuk memuat ulang pengumuman)
///  - `message.hidden`  `{ id }` (disembunyikan moderator)
///
/// Gagal tersambung tidak dianggap error: provider tetap memakai polling.
class PublicChatRealtime {
  PublicChatRealtime({required this.onEvent, required this.onLiveChanged});

  final void Function(String event, Map<String, dynamic> data) onEvent;
  final ValueChanged<bool> onLiveChanged;

  static const _events = ['message.created', 'pins.changed', 'message.hidden'];

  PusherChannelsClient? _client;
  final List<StreamSubscription> _subs = [];
  bool _live = false;
  bool _connecting = false;

  /// `null` = belum dicek; `false` = realtime dimatikan di server.
  Map<String, dynamic>? _config;
  bool _configChecked = false;

  bool get isLive => _live;
  bool get isActive => _client != null || _connecting;

  void _setLive(bool value) {
    if (value == _live) return;
    _live = value;
    onLiveChanged(value);
  }

  Future<void> connect() async {
    if (isActive) return;
    _connecting = true;
    try {
      if (!_configChecked) {
        final response = await ApiClient.instance.get(ApiConstants.realtimeConfig);
        final realtime = response.data is Map ? response.data['realtime'] : null;
        _config = realtime is Map ? Map<String, dynamic>.from(realtime) : null;
        _configChecked = true;
      }
      final cfg = _config;
      final token = await AppStorage.getToken();
      if (cfg == null || cfg['driver'] != 'reverb' || token == null || token.isEmpty || !_connecting) return;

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
        // Coba sambung ulang terus (dengan jeda), polling menutup celahnya.
        connectionErrorHandler: (error, trace, refresh) => refresh(),
        minimumReconnectDelayDuration: const Duration(seconds: 3),
      );

      final channel = client.privateChannel(
        'private-public-chat',
        authorizationDelegate: EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
          authorizationEndpoint: Uri.parse('${ApiConstants.baseUrl}${ApiConstants.broadcastingAuth}'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ),
      );

      for (final name in _events) {
        _subs.add(channel.bind(name).listen((e) => onEvent(name, e.tryGetDataAsMap() ?? const {})));
      }
      _subs
        ..add(channel.whenSubscriptionSucceeded().listen((_) => _setLive(true)))
        ..add(channel.onSubscriptionError().listen((_) => _setLive(false)))
        ..add(client.onConnectionEstablished.listen((_) => channel.subscribeIfNotUnsubscribed()))
        ..add(client.lifecycleStream.listen((state) {
          if (state != PusherChannelsClientLifeCycleState.establishedConnection) _setLive(false);
        }));

      _client = client;
      unawaited(client.connect());
    } catch (e) {
      debugPrint('Realtime Chat Publik tidak tersedia, memakai polling: $e');
    } finally {
      _connecting = false;
    }
  }

  void disconnect() {
    _connecting = false;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _client?.dispose();
    _client = null;
    _setLive(false);
  }

  /// Dipanggil saat akun berganti: konfigurasi dan token dibaca ulang.
  void resetSession() {
    disconnect();
    _config = null;
    _configChecked = false;
  }
}
