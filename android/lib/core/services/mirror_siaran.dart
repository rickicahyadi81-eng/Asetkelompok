import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;

import '../constants/api_endpoints.dart';
import 'api_service.dart';

enum StatusMirror { siap, menyiapkan, menunggu, tersambung, galat }

/// Siaran layar HP ke halaman `/mirror` (layar TV) lewat WebRTC.
///
/// Urutan wajib di Android 14+: izin rekam layar -> layanan foreground mediaProjection ->
/// getDisplayMedia. Server Laravel hanya menukar SDP; videonya lewat STUN/TURN Cloudflare.
/// Disimpan sebagai singleton agar siaran tetap jalan saat pengguna berpindah layar aplikasi.
class MirrorSiaran extends ChangeNotifier {
  static final MirrorSiaran instance = MirrorSiaran._();
  MirrorSiaran._();

  static const _kanal = MethodChannel('siaset/mirror');

  /// Tinggi maksimal video yang dikirim; cukup tajam untuk tampilan aplikasi di TV.
  static const _tinggiMaks = 1280.0;
  static const _bitrateMaks = 1200000;
  static const _fpsMaks = 15;

  StatusMirror status = StatusMirror.siap;
  String? pesan;
  int? nomorSlot;
  String? hostLayar;

  RTCPeerConnection? _pc;
  MediaStream? _stream;
  String? _sesi;
  String? _kodeSiaran;
  Timer? _pantau;
  Timer? _putus;
  bool _berhenti = false;

  bool get aktif => status == StatusMirror.menyiapkan || status == StatusMirror.menunggu || status == StatusMirror.tersambung;

  /// Cek apakah teks hasil pindai adalah QR Mirror ke TV.
  static bool qrMirror(String teks) {
    final uri = Uri.tryParse(teks.trim());
    return uri != null && uri.path.endsWith('/mirror/gabung') && uri.queryParameters.containsKey('s');
  }

  Future<void> mulai(String qr) async {
    if (aktif) await hentikan();
    _berhenti = false;

    final uri = Uri.tryParse(qr.trim());
    final s = uri?.queryParameters['s'];
    final n = int.tryParse(uri?.queryParameters['n'] ?? '');
    final t = uri?.queryParameters['t'];
    if (uri == null || s == null || n == null || t == null) {
      return _gagal('QR tidak dikenali. Pindai QR yang tampil di halaman Mirror ke TV.');
    }

    // Token login hanya berlaku di server tempat aplikasi login.
    final asalApi = Uri.parse(ApiEndpoints.baseUrl);
    if (uri.host != asalApi.host) {
      return _gagal('QR ini dari server ${uri.host}, sedangkan aplikasi terhubung ke ${asalApi.host}. '
          'Samakan server di menu Profil → Host Server API.');
    }

    _sesi = s;
    nomorSlot = n;
    hostLayar = uri.host;
    _ubah(StatusMirror.menyiapkan, 'Menyiapkan siaran…');

    try {
      final ice = await ApiService().get(ApiEndpoints.mirrorIce);
      final iceServers = List<Map<String, dynamic>>.from(
        ((ice['data']?['ice_servers'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)),
      );

      final izin = await Helper.requestCapturePermission(fullScreenOnly: true);
      if (!izin) {
        await _gagal('Izin rekam layar tidak diberikan.');
        return;
      }
      if (_berhenti) return;

      await _kanal.invokeMethod('mulaiLayanan');

      _stream = await navigator.mediaDevices.getDisplayMedia(<String, dynamic>{'video': true, 'audio': false});
      final track = _stream!.getVideoTracks().first;

      _pc = await createPeerConnection(<String, dynamic>{
        'iceServers': iceServers,
        'sdpSemantics': 'unified-plan',
      });
      _pc!.onConnectionState = _saatKoneksiBerubah;

      final sender = await _pc!.addTrack(track, _stream!);
      final offer = await _pc!.createOffer(<String, dynamic>{});
      await _pc!.setLocalDescription(offer);
      await _tungguIce();
      final lokal = await _pc!.getLocalDescription();
      if (_berhenti) return;

      final hasil = await ApiService().post(ApiEndpoints.mirrorGabung, {'s': s, 'n': n, 't': t, 'offer': lokal!.sdp});
      _kodeSiaran = hasil['data']?['kode_siaran']?.toString();
      _ubah(StatusMirror.menunggu, 'Menunggu layar TV menerima siaran…');

      final answer = await _tungguAnswer();
      if (answer == null || _berhenti) return;
      await _pc!.setRemoteDescription(RTCSessionDescription(answer, 'answer'));
      await _batasiKualitas(sender);

      // Pantau terus: bila slot dikosongkan dari TV atau halaman TV dimuat ulang, siaran berhenti.
      _pantau = Timer.periodic(const Duration(seconds: 5), (_) => _cekMasihAda());
    } catch (e) {
      await _gagal(e is String ? e : 'Gagal memulai siaran: $e');
    }
  }

  Future<void> hentikan({String? alasan}) async {
    _berhenti = true;
    _pantau?.cancel();
    _putus?.cancel();
    final sesi = _sesi, nomor = nomorSlot, kode = _kodeSiaran;
    _kodeSiaran = null;

    try {
      await _pc?.close();
    } catch (_) {}
    _pc = null;
    try {
      for (final t in _stream?.getTracks() ?? <MediaStreamTrack>[]) {
        await t.stop();
      }
      await _stream?.dispose();
    } catch (_) {}
    _stream = null;
    try {
      await _kanal.invokeMethod('hentikanLayanan');
    } catch (_) {}

    if (sesi != null && nomor != null && kode != null) {
      // Beri tahu server agar slot di TV kembali menampilkan QR. Gagal pun tidak masalah.
      unawaited(ApiService().post(ApiEndpoints.mirrorBerhenti, {'s': sesi, 'n': nomor, 'kode': kode}).catchError((_) => <String, dynamic>{}));
    }

    if (status != StatusMirror.galat) {
      _ubah(StatusMirror.siap, alasan);
    }
  }

  // ---------------------------------------------------------------------------

  void _saatKoneksiBerubah(RTCPeerConnectionState state) {
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _putus?.cancel();
        _ubah(StatusMirror.tersambung, 'Layar HP sedang tampil di TV (slot $nomorSlot).');
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        // Sinyal paket data sempat hilang: beri waktu untuk pulih sendiri.
        _putus?.cancel();
        _putus = Timer(const Duration(seconds: 12), () {
          if (aktif) hentikan(alasan: 'Koneksi ke layar TV terputus.');
        });
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        if (aktif) _gagal('Koneksi ke layar TV gagal. Periksa sinyal internet, lalu pindai QR lagi.');
        break;
      default:
        break;
    }
  }

  /// Answer dikirim sekali jadi (tanpa trickle ICE), jadi tunggu kandidat ICE terkumpul dulu.
  Future<void> _tungguIce() async {
    final selesai = Completer<void>();
    _pc!.onIceGatheringState = (st) {
      if (st == RTCIceGatheringState.RTCIceGatheringStateComplete && !selesai.isCompleted) selesai.complete();
    };
    await selesai.future.timeout(const Duration(seconds: 4), onTimeout: () {});
  }

  Future<String?> _tungguAnswer() async {
    final batas = DateTime.now().add(const Duration(seconds: 45));
    while (!_berhenti && DateTime.now().isBefore(batas)) {
      await Future.delayed(const Duration(seconds: 1));
      final (kode, data) = await _cekJawaban();
      if (kode == 410) {
        await _gagal(data?['pesan']?.toString() ?? 'Slot di layar TV sudah direset.');
        return null;
      }
      final answer = data?['data']?['answer'];
      if (answer is String && answer.isNotEmpty) return answer;
    }
    if (!_berhenti) await _gagal('Layar TV tidak merespons. Pastikan halaman Mirror ke TV masih terbuka.');
    return null;
  }

  Future<void> _cekMasihAda() async {
    if (!aktif || _kodeSiaran == null) return;
    final (kode, _) = await _cekJawaban();
    if (kode == 410) {
      await hentikan(alasan: 'Siaran dihentikan dari layar TV.');
    }
  }

  /// Panggil endpoint jawaban langsung agar kode status HTTP (410 = siaran sudah tidak ada) terbaca.
  Future<(int, Map<String, dynamic>?)> _cekJawaban() async {
    try {
      final uri = Uri.parse(ApiEndpoints.mirrorJawaban).replace(queryParameters: {
        's': _sesi!,
        'n': '$nomorSlot',
        'kode': _kodeSiaran!,
      });
      final token = await ApiService().getToken();
      final res = await http.get(uri, headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      }).timeout(const Duration(seconds: 10));
      final body = jsonDecode(res.body);
      return (res.statusCode, body is Map<String, dynamic> ? body : null);
    } catch (_) {
      return (0, null); // gangguan jaringan sesaat: coba lagi pada putaran berikutnya
    }
  }

  /// Turunkan resolusi, fps, dan bitrate agar hemat kuota dan ringan diputar 6 sekaligus di TV.
  Future<void> _batasiKualitas(RTCRtpSender sender) async {
    try {
      final ukuran = ui.PlatformDispatcher.instance.views.first.physicalSize;
      final sisiPanjang = math.max(ukuran.width, ukuran.height);
      final skala = math.max(1.0, sisiPanjang / _tinggiMaks);
      final p = sender.parameters;
      final enc = (p.encodings == null || p.encodings!.isEmpty) ? [RTCRtpEncoding()] : p.encodings!;
      for (final e in enc) {
        e.maxBitrate = _bitrateMaks;
        e.maxFramerate = _fpsMaks;
        e.scaleResolutionDownBy = skala;
      }
      p.encodings = enc;
      await sender.setParameters(p);
    } catch (e) {
      debugPrint('Mirror: gagal membatasi kualitas video: $e');
    }
  }

  Future<void> _gagal(String alasan) async {
    status = StatusMirror.galat;
    pesan = alasan;
    notifyListeners();
    await hentikan();
    status = StatusMirror.galat;
    pesan = alasan;
    notifyListeners();
  }

  void _ubah(StatusMirror s, String? p) {
    status = s;
    pesan = p;
    notifyListeners();
  }
}
