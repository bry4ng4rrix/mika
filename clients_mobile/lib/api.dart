/// Accès à l'API publique du bar (`/api/v1/public/...`) : pas de compte ni de jeton.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// `flutter run --dart-define=API_URL=https://…`. Sans valeur : même adresse que la page (web),
/// sinon l'API locale vue depuis l'émulateur Android.
final String apiUrl = const String.fromEnvironment('API_URL').isNotEmpty
    ? const String.fromEnvironment('API_URL')
    : kIsWeb
    ? Uri.base.origin
    : 'http://10.0.2.2:8000';

/// Adresse complète d'un fichier servi par l'API (/media/...).
String? mediaUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  return path.startsWith('/') ? '$apiUrl$path' : path;
}

class ApiError implements Exception {
  ApiError(this.status, this.message);
  final int status;
  final String message;

  @override
  String toString() => status == 429 ? 'Trop de demandes envoyées coup sur coup. Patientez une minute.' : message;
}

/// Client HTTP remplaçable dans les tests.
http.Client client = http.Client();

Future<dynamic> _requete(String chemin, {Map<String, Object?>? params, Object? body}) async {
  final uri = Uri.parse(
    '$apiUrl/api/v1/public$chemin',
  ).replace(queryParameters: params == null ? null : {for (final e in params.entries) e.key: '${e.value}'});
  final http.Response rep;
  try {
    rep = body == null
        ? await client.get(uri)
        : await client.post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
  } catch (_) {
    throw ApiError(0, 'Impossible de joindre le bar. Vérifiez votre connexion.');
  }
  Object? donnees;
  try {
    donnees = rep.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(rep.bodyBytes));
  } catch (_) {
    donnees = null;
  }
  if (rep.statusCode >= 400) {
    // Erreurs de l'API : {"detail": "...", "errors": [{"field", "message"}]}.
    final detail = donnees is Map ? donnees['detail'] : null;
    throw ApiError(rep.statusCode, detail is String ? detail : 'Une erreur est survenue. Réessayez.');
  }
  return donnees;
}

// --------------------------------------------------------------------- //
// Modèles
// --------------------------------------------------------------------- //

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String? _texte(Object? v) => v == null || '$v'.isEmpty ? null : '$v';

/// L'API renvoie les noms en minuscules : « le comptoir » devient « Le Comptoir ».
String titre(String texte) =>
    texte.split(' ').map((m) => m.isEmpty ? m : '${m[0].toUpperCase()}${m.substring(1)}').join(' ');

class Bar {
  Bar.json(Map<String, dynamic> j)
    : id = _int(j['id']),
      nom = titre('${j['name']}'),
      adresse = _texte(j['address']),
      telephone = _texte(j['phone']);
  final int id;
  final String nom;
  final String? adresse, telephone;
}

class Infos {
  Infos.json(Map<String, dynamic> j)
    : nom = titre('${j['name']}'),
      logo = mediaUrl(j['logo_url'] as String?),
      telephone = _texte(j['phone']),
      ville = _texte(j['city']) == null ? null : titre('${j['city']}'),
      bars = [for (final b in j['bars'] as List) Bar.json(b)];
  final String nom;
  final String? logo, telephone, ville;
  final List<Bar> bars;
}

class Soiree {
  Soiree.json(Map<String, dynamic> j)
    : id = _int(j['id']),
      bar = Bar.json(j['bar']),
      titre = '${j['title']}',
      description = _texte(j['description']),
      debut = DateTime.parse('${j['starts_at']}').toLocal(),
      fin = j['ends_at'] == null ? null : DateTime.parse('${j['ends_at']}').toLocal(),
      affiche = mediaUrl(j['image_url'] as String?);
  final int id;
  final Bar bar;
  final String titre;
  final String? description, affiche;
  final DateTime debut;
  final DateTime? fin;
}

class Reservation {
  Reservation.json(Map<String, dynamic> j)
    : bar = Bar.json(j['bar']),
      nom = titre('${j['customer_name']}'),
      personnes = _int(j['party_size']),
      date = DateTime.parse('${j['reserved_for']}').toLocal();
  final Bar bar;
  final String nom;
  final int personnes;
  final DateTime date;
}

// --------------------------------------------------------------------- //
// Endpoints
// --------------------------------------------------------------------- //

Future<Infos> infos() async => Infos.json(await _requete('/info'));

/// shortcut: une seule page de 100 soirées à venir ; paginer si un bar en annonce davantage.
Future<List<Soiree>> soirees() async {
  final j = await _requete('/events', params: {'page_size': 100}) as Map;
  return [for (final s in j['items'] as List) Soiree.json(s)];
}

/// Demande « en attente » : le bar rappelle le client pour confirmer.
Future<Reservation> reserver({
  required int barId,
  int? soireeId,
  required String nom,
  required String telephone,
  required int personnes,
  required DateTime date,
  String? note,
}) async => Reservation.json(
  await _requete(
    '/reservations',
    body: {
      'bar_id': barId,
      'event_id': soireeId,
      'customer_name': nom,
      'phone': telephone,
      'party_size': personnes,
      // L'API exige le fuseau horaire : envoyé en UTC.
      'reserved_for': date.toUtc().toIso8601String(),
      'note': note,
    },
  ),
);
