import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/dimensions.dart';
import '../../core/api/paged_controller.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../shared/utils/api_form.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/list_page.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/product_avatar.dart';
import '../../shared/widgets/search_field.dart';
import '../../shared/widgets/status_badge.dart';
import 'bar_repository.dart';
import 'event_dialog.dart';

/// Événements des bars : l'ADMIN les prépare, puis les publie sur la page publique.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  static final _when = DateFormat('EEE d MMM, HH:mm', 'fr');

  late final PagedController<BarEvent> _controller = PagedController(
    (query) => context.read<BarRepository>().events(query),
    filters: const {'upcoming': true},
    liveEntities: const {'event'},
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

  Future<void> _edit([BarEvent? event]) async {
    final saved = await showEventDialog(context, event: event);
    if (saved != null && mounted) await _controller.refresh();
  }

  Future<void> _publish(BarEvent event, bool publish) async {
    final repository = context.read<BarRepository>();
    final done = await runApiAction(
      context,
      () => repository.saveEvent(event.id, {'is_published': publish}),
      success: publish ? 'Publié sur la page publique.' : 'Retiré de la page publique.',
    );
    if (done && mounted) await _controller.refresh();
  }

  Future<void> _delete(BarEvent event) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Supprimer « ${event.title} » ?',
      message: 'L\'affiche est supprimée. Les réservations déjà reçues sont conservées.',
      confirmLabel: 'Supprimer',
      type: ConfirmationType.danger,
    );
    if (!confirmed || !mounted) return;
    final repository = context.read<BarRepository>();
    final done = await runApiAction(context, () => repository.deleteEvent(event.id), success: 'Événement supprimé.');
    if (done && mounted) await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    Widget poster(BarEvent event, double size) =>
        ProductAvatar(name: event.title, imageUrl: event.imageUrl, size: size);

    Widget publishSwitch(BarEvent event) => Tooltip(
      message: event.isPublished ? 'Retirer de la page publique' : 'Publier sur la page publique',
      child: Switch(value: event.isPublished, onChanged: (value) => _publish(event, value)),
    );

    Widget actions(BarEvent event) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(tooltip: 'Modifier', onPressed: () => _edit(event), icon: const Icon(Icons.edit_outlined)),
        IconButton(
          tooltip: 'Supprimer',
          onPressed: () => _delete(event),
          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
      ],
    );

    StatusBadge published(BarEvent event) => event.isPublished
        ? const StatusBadge('Publié', tone: BadgeTone.success, icon: Icons.public)
        : const StatusBadge('Brouillon');

    return ListPage(
      title: 'Événements',
      controller: _controller,
      countLabel: (total) => '$total événement${total > 1 ? 's' : ''}',
      search: AppSearchField(
        hint: 'Titre de l\'événement',
        onChanged: (value) => _controller.setFilter('search', value),
      ),
      quickFilters: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Wrap(
          spacing: Gaps.sm,
          children: [
            for (final (value, label) in const [(true, 'À venir'), (false, 'Passés'), (null, 'Tous')])
              ChoiceChip(
                label: Text(label),
                selected: _controller.filter('upcoming') == value,
                onSelected: (_) => _controller.updateFilters({
                  'upcoming': value,
                  // Passés : le plus récent d'abord.
                  'sort': value == false ? '-starts_at' : null,
                }),
              ),
          ],
        ),
      ),
      primaryAction: PrimaryAction(label: 'Nouvel événement', icon: Icons.add, onPressed: _edit),
      body: PagedListView<BarEvent>(
        controller: _controller,
        onTap: _edit,
        emptyTitle: 'Aucun événement',
        emptyMessage:
            'Annoncez une soirée, un concert ou un match : publié, il apparaît dans l\'application des clients.',
        columns: [
          TableColumnDef('Affiche', (event) => poster(event, 44)),
          TableColumnDef.text('Titre', (event) => event.title),
          TableColumnDef.text('Bar', (event) => event.store.label),
          TableColumnDef.text('Date', (event) => _when.format(event.startsAt.toLocal())),
          TableColumnDef('Statut', published),
          TableColumnDef('Publier', publishSwitch),
          TableColumnDef('Actions', actions),
        ],
        cardBuilder: (context, event) {
          final text = Theme.of(context).textTheme;
          return AppCard(
            onTap: () => _edit(event),
            padding: const EdgeInsets.all(Gaps.sm),
            child: Row(
              children: [
                poster(event, 64),
                const SizedBox(width: Gaps.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.title, style: text.titleSmall),
                      Text(_when.format(event.startsAt.toLocal()), style: text.bodyMedium),
                      Text(event.store.label, style: text.bodySmall),
                      const SizedBox(height: Gaps.xs),
                      published(event),
                    ],
                  ),
                ),
                publishSwitch(event),
              ],
            ),
          );
        },
      ),
    );
  }
}
