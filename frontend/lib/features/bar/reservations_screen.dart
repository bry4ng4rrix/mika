import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/dimensions.dart';
import '../../app/theme/typography.dart';
import '../../core/api/paged_controller.dart';
import '../../core/auth/permissions.dart';
import '../../core/auth/session_controller.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../shared/utils/api_form.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/list_page.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/search_field.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/store_selector.dart';
import 'bar_repository.dart';

StatusBadge reservationBadge(ReservationStatus status) => switch (status) {
  ReservationStatus.pending => StatusBadge(status.label, tone: BadgeTone.warning, icon: Icons.schedule),
  ReservationStatus.confirmed => StatusBadge(status.label, tone: BadgeTone.success, icon: Icons.check),
  ReservationStatus.cancelled => StatusBadge(status.label, tone: BadgeTone.danger),
};

/// Réservations reçues de la page publique : l'équipe rappelle le client puis confirme ou annule.
class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  static final _day = DateFormat('EEE d MMM', 'fr');

  static String _today() {
    final now = DateTime.now();
    return apiDateTime(DateTime(now.year, now.month, now.day));
  }

  late final PagedController<Reservation> _controller = PagedController(
    (query) => context.read<BarRepository>().reservations(query),
    filters: {'status': ReservationStatus.pending.code, 'date_from': _today()},
    liveEntities: const {'reservation'},
  );

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _set(Reservation reservation, ReservationStatus status) async {
    if (status == ReservationStatus.cancelled) {
      final confirmed = await showConfirmation(
        context,
        title: 'Annuler la réservation de ${Formats.title(reservation.customerName)} ?',
        message: 'Prévenez le client par téléphone : ${reservation.phone}.',
        confirmLabel: 'Annuler la réservation',
        cancelLabel: 'Garder',
        type: ConfirmationType.danger,
      );
      if (!confirmed || !mounted) return;
    }
    final repository = context.read<BarRepository>();
    final done = await runApiAction(
      context,
      () => repository.setStatus(reservation.id, status),
      success: status == ReservationStatus.confirmed ? 'Réservation confirmée.' : 'Réservation annulée.',
    );
    if (done && mounted) await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().requireUser;
    final canUpdate = user.can(Perm.reservationUpdate);

    Widget actions(Reservation r) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canUpdate && r.status != ReservationStatus.confirmed)
          IconButton(
            tooltip: 'Confirmer',
            onPressed: () => _set(r, ReservationStatus.confirmed),
            icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
          ),
        if (canUpdate && r.status != ReservationStatus.cancelled)
          IconButton(
            tooltip: 'Annuler',
            onPressed: () => _set(r, ReservationStatus.cancelled),
            icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
          ),
      ],
    );

    String people(Reservation r) => '${r.partySize} personne${r.partySize > 1 ? 's' : ''}';

    return ListPage(
      title: 'Réservations',
      controller: _controller,
      countLabel: (total) => '$total réservation${total > 1 ? 's' : ''}',
      search: AppSearchField(hint: 'Nom ou téléphone', onChanged: (value) => _controller.setFilter('search', value)),
      quickFilters: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Wrap(
          spacing: Gaps.sm,
          runSpacing: Gaps.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final status in [...ReservationStatus.values, null])
              ChoiceChip(
                label: Text(status?.label ?? 'Toutes'),
                selected: _controller.filter('status') == status?.code,
                onSelected: (_) => _controller.setFilter('status', status?.code),
              ),
            FilterChip(
              label: const Text('À venir'),
              selected: _controller.filter('date_from') != null,
              onSelected: (on) => _controller.setFilter('date_from', on ? _today() : null),
            ),
            if (user.can(Perm.storeView))
              SizedBox(
                width: 220,
                child: StoreSelector(
                  dense: true,
                  barsOnly: true,
                  value: _controller.filter('store_id') as int?,
                  allLabel: 'Tous les bars',
                  onChanged: (store) => _controller.setFilter('store_id', store?.id),
                ),
              ),
          ],
        ),
      ),
      body: PagedListView<Reservation>(
        controller: _controller,
        emptyTitle: 'Aucune réservation',
        emptyMessage: 'Les demandes envoyées depuis l\'application des clients arrivent ici en direct.',
        columns: [
          TableColumnDef.text('Date', (r) => '${_day.format(r.reservedFor.toLocal())}, ${Formats.time(r.reservedFor)}'),
          TableColumnDef.text('Client', (r) => '${Formats.title(r.customerName)}\n${r.phone}'),
          TableColumnDef.text('Personnes', (r) => '${r.partySize}'),
          TableColumnDef.text('Bar', (r) => r.store.label),
          TableColumnDef.text('Soirée', (r) => r.eventTitle ?? '—'),
          TableColumnDef('Statut', (r) => reservationBadge(r.status)),
          TableColumnDef('Actions', actions),
        ],
        cardBuilder: (context, r) {
          final text = Theme.of(context).textTheme;
          return AppCard(
            padding: const EdgeInsets.fromLTRB(Gaps.md, Gaps.md, Gaps.xs, Gaps.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // L'heure d'abord : c'est ce que l'équipe cherche en ouvrant l'écran.
                SizedBox(
                  width: 72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Formats.time(r.reservedFor), style: AppFonts.display(text.headlineSmall)),
                      Text(_day.format(r.reservedFor.toLocal()), style: text.bodySmall),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Formats.title(r.customerName), style: text.titleSmall),
                      Text('${people(r)}, ${r.store.label}', style: text.bodyMedium),
                      Text(r.phone, style: text.bodySmall),
                      if (r.eventTitle != null)
                        Text(r.eventTitle!, style: text.bodySmall?.copyWith(color: AppColors.litchi)),
                      if (r.note != null)
                        Text(Formats.capitalize(r.note), style: text.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                      const SizedBox(height: Gaps.xs),
                      reservationBadge(r.status),
                    ],
                  ),
                ),
                actions(r),
              ],
            ),
          );
        },
      ),
    );
  }
}
