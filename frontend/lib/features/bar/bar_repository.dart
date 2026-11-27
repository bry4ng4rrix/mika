import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/paged.dart';
import '../../core/utils/json.dart';
import '../../shared/models/refs.dart';

/// Événement d'un bar (soirée, concert), visible sur la page publique une fois publié.
class BarEvent {
  const BarEvent({
    required this.id,
    required this.store,
    required this.title,
    required this.startsAt,
    required this.isPublished,
    this.description,
    this.endsAt,
    this.imageUrl,
  });

  factory BarEvent.fromJson(Json json) => BarEvent(
    id: toInt(json['id']),
    store: StoreRef.fromJson(json['store'] as Json),
    title: '${json['title']}',
    description: toStringOrNull(json['description']),
    startsAt: DateTime.parse('${json['starts_at']}'),
    endsAt: json['ends_at'] == null ? null : DateTime.parse('${json['ends_at']}'),
    imageUrl: toStringOrNull(json['image_url']),
    isPublished: json['is_published'] == true,
  );

  final int id;
  final StoreRef store;
  final String title;
  final String? description;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? imageUrl;
  final bool isPublished;
}

enum ReservationStatus {
  pending('PENDING', 'À confirmer'),
  confirmed('CONFIRMED', 'Confirmée'),
  cancelled('CANCELLED', 'Annulée');

  const ReservationStatus(this.code, this.label);
  final String code;
  final String label;

  static ReservationStatus fromCode(Object? code) =>
      values.firstWhere((status) => status.code == code, orElse: () => pending);
}

/// Demande de réservation envoyée depuis la page publique.
class Reservation {
  const Reservation({
    required this.id,
    required this.store,
    required this.customerName,
    required this.phone,
    required this.partySize,
    required this.reservedFor,
    required this.status,
    this.eventTitle,
    this.note,
  });

  factory Reservation.fromJson(Json json) => Reservation(
    id: toInt(json['id']),
    store: StoreRef.fromJson(json['store'] as Json),
    customerName: '${json['customer_name']}',
    phone: '${json['phone']}',
    partySize: toInt(json['party_size']),
    reservedFor: DateTime.parse('${json['reserved_for']}'),
    status: ReservationStatus.fromCode(json['status']),
    eventTitle: toStringOrNull((json['event'] as Json?)?['title']),
    note: toStringOrNull(json['note']),
  );

  final int id;
  final StoreRef store;
  final String customerName;
  final String phone;
  final int partySize;
  final DateTime reservedFor;
  final ReservationStatus status;
  final String? eventTitle;
  final String? note;
}

/// Dates envoyées avec leur fuseau (l'API refuse une date sans fuseau).
String apiDateTime(DateTime value) => value.toUtc().toIso8601String();

class BarRepository {
  BarRepository(this._api);

  final ApiClient _api;

  Future<Paged<BarEvent>> events(PageQuery query) async =>
      Paged.fromJson(await _api.get('/events', query: query.toQuery()) as Json, BarEvent.fromJson);

  Future<BarEvent> saveEvent(int? id, Json data) async => BarEvent.fromJson(
    (id == null ? await _api.post('/events', data: data) : await _api.patch('/events/$id', data: data)) as Json,
  );

  Future<void> deleteEvent(int id) => _api.delete('/events/$id');

  /// Affiche JPEG, PNG ou WebP (5 Mo maximum) ; le serveur reconnaît le format au contenu.
  Future<BarEvent> uploadPoster(int id, List<int> bytes, String fileName) async => BarEvent.fromJson(
    await _api.post(
          '/events/$id/image',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
        )
        as Json,
  );

  Future<Paged<Reservation>> reservations(PageQuery query) async =>
      Paged.fromJson(await _api.get('/reservations', query: query.toQuery()) as Json, Reservation.fromJson);

  Future<Reservation> setStatus(int id, ReservationStatus status) async =>
      Reservation.fromJson(await _api.patch('/reservations/$id', data: {'status': status.code}) as Json);
}
