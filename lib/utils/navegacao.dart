import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Destino de uma rota: coordenadas quando houver, senão o endereço em texto.
class DestinoRota {
  final double? latitude;
  final double? longitude;
  final String? endereco;

  const DestinoRota({this.latitude, this.longitude, this.endereco});

  bool get temCoordenadas =>
      latitude != null &&
      longitude != null &&
      !(latitude == 0 && longitude == 0);

  bool get valido =>
      temCoordenadas || (endereco != null && endereco!.trim().isNotEmpty);

  String get _alvo => temCoordenadas ? '$latitude,$longitude' : endereco!;
}

enum AppNavegacao { waze, googleMaps }

extension on AppNavegacao {
  String get pacoteAndroid => switch (this) {
    AppNavegacao.waze => 'com.waze',
    AppNavegacao.googleMaps => 'com.google.android.apps.maps',
  };

  /// Link próprio do app: já abre em modo navegação.
  String linkNativo(DestinoRota d) => switch (this) {
    AppNavegacao.waze =>
      d.temCoordenadas
          ? 'waze://?ll=${d._alvo}&navigate=yes'
          : 'waze://?q=${Uri.encodeComponent(d._alvo)}&navigate=yes',
    AppNavegacao.googleMaps =>
      'google.navigation:q=${Uri.encodeComponent(d._alvo)}&mode=d',
  };

  /// Link web: reserva quando o app não está instalado (e no iOS).
  Uri linkWeb(DestinoRota d) => switch (this) {
    AppNavegacao.waze => Uri.https('waze.com', '/ul', {
      d.temCoordenadas ? 'll' : 'q': d._alvo,
      'navigate': 'yes',
    }),
    AppNavegacao.googleMaps => Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': d._alvo,
      'travelmode': 'driving',
    }),
  };
}

/// Pergunta Waze ou Google Maps e abre a rota até [destino].
Future<void> abrirRota(BuildContext context, DestinoRota destino) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!destino.valido) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Este restaurante não tem endereço cadastrado.'),
      ),
    );
    return;
  }

  final app = await showModalBottomSheet<AppNavegacao>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Abrir rota com',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.navigation_outlined,
              color: Color(0xFF33CCFF),
            ),
            title: const Text('Waze'),
            onTap: () => Navigator.pop(ctx, AppNavegacao.waze),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined, color: Color(0xFF34A853)),
            title: const Text('Google Maps'),
            onTap: () => Navigator.pop(ctx, AppNavegacao.googleMaps),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (app == null) return;

  if (!await _abrir(app, destino)) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Não foi possível abrir o app de navegação.'),
      ),
    );
  }
}

Future<bool> _abrir(AppNavegacao app, DestinoRota destino) async {
  // Android: manda direto pro pacote escolhido. Sem isso o sistema pergunta
  // "abrir com", porque Waze/OsmAnd/Chrome também aceitam esses links.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final intent = AndroidIntent(
        action: 'action_view',
        data: app.linkNativo(destino),
        package: app.pacoteAndroid,
      );
      if (await intent.canResolveActivity() ?? false) {
        await intent.launch();
        return true;
      }
    } catch (e) {
      debugPrint('abrirRota: intent ${app.pacoteAndroid} falhou: $e');
    }
  }

  // App não instalado (ou iOS): abre o link web.
  final uri = app.linkWeb(destino);
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('abrirRota: falha ao abrir $uri: $e');
    return false;
  }
}
