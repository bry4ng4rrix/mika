import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/dimensions.dart';
import '../../core/api/api_client.dart';
import '../../core/utils/media.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/notifications.dart';
import '../../shared/utils/api_form.dart';
import '../../shared/utils/validators.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/store_selector.dart';
import 'bar_repository.dart';

/// Création ou modification d'un événement, avec son affiche. Renvoie l'événement enregistré.
Future<BarEvent?> showEventDialog(BuildContext context, {BarEvent? event}) => showDialog<BarEvent>(
  context: context,
  builder: (_) => _EventDialog(event: event),
);

class _EventDialog extends StatefulWidget {
  const _EventDialog({this.event});

  final BarEvent? event;

  @override
  State<_EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends State<_EventDialog> with ApiFormState {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.event?.title);
  late final _description = TextEditingController(text: widget.event?.description);
  late int? _storeId = widget.event?.store.id;
  late DateTime? _startsAt = widget.event?.startsAt.toLocal();
  late DateTime? _endsAt = widget.event?.endsAt?.toLocal();
  late bool _published = widget.event?.isPublished ?? false;
  XFile? _poster;
  Uint8List? _posterBytes;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPoster() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _poster = file;
      _posterBytes = bytes;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_storeId == null || _startsAt == null) {
      Notify.warning(context, 'Choisissez le bar et la date de début.');
      return;
    }
    final repository = context.read<BarRepository>();
    final existing = widget.event;
    var saved = await submitToApi(
      () => repository.saveEvent(existing?.id, {
        'store_id': _storeId,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'starts_at': apiDateTime(_startsAt!),
        'ends_at': _endsAt == null ? null : apiDateTime(_endsAt!),
        'is_published': _published,
      }),
    );
    if (saved != null && _posterBytes != null) {
      final posterName = _poster!.name.isEmpty ? 'affiche' : _poster!.name;
      saved = await submitToApi(() => repository.uploadPoster(saved!.id, _posterBytes!, posterName)) ?? saved;
    }
    if (saved == null || !mounted) return;
    Notify.success(context, existing == null ? 'Événement créé.' : 'Événement modifié.');
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final posterUrl = resolveMediaUrl(widget.event?.imageUrl, context.read<ApiClient>().baseUrl);
    final poster = _posterBytes != null
        ? Image.memory(_posterBytes!, fit: BoxFit.cover)
        : posterUrl != null
        ? Image.network(posterUrl, fit: BoxFit.cover)
        : Icon(Icons.add_photo_alternate_outlined, size: 40, color: scheme.onSurfaceVariant);

    return AppDialog(
      title: widget.event == null ? 'Nouvel événement' : 'Modifier l\'événement',
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Affiche au format portrait, comme sur la page publique.
            Center(
              child: Semantics(
                button: true,
                label: 'Choisir l\'affiche',
                child: InkWell(
                  onTap: _pickPoster,
                  borderRadius: BorderRadius.circular(Radii.md),
                  child: Container(
                    width: 132,
                    height: 176,
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(Radii.md),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: SizedBox.expand(
                      child: FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: poster),
                    ),
                  ),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _pickPoster,
              icon: const Icon(Icons.image_outlined),
              label: Text(posterUrl == null && _posterBytes == null ? 'Ajouter une affiche' : 'Changer l\'affiche'),
            ),
            const SizedBox(height: Gaps.sm),
            AppTextField(
              label: 'Titre',
              controller: _title,
              required: true,
              errorText: errorFor('title'),
              validator: Validators.text(required: true, min: 2, max: 150),
            ),
            const SizedBox(height: Gaps.md),
            StoreSelector(value: _storeId, barsOnly: true, onChanged: (store) => setState(() => _storeId = store?.id)),
            const SizedBox(height: Gaps.md),
            _DateTimeField(label: 'Début', value: _startsAt, onChanged: (value) => setState(() => _startsAt = value)),
            const SizedBox(height: Gaps.md),
            _DateTimeField(
              label: 'Fin (facultatif)',
              value: _endsAt,
              initial: _startsAt?.add(const Duration(hours: 4)),
              onChanged: (value) => setState(() => _endsAt = value),
              onClear: () => setState(() => _endsAt = null),
              errorText: errorFor('ends_at'),
            ),
            const SizedBox(height: Gaps.md),
            AppTextField(
              label: 'Description',
              controller: _description,
              maxLines: 4,
              hint: 'Programme, artistes, dress code...',
              errorText: errorFor('description'),
              validator: Validators.text(required: false, max: 5000),
            ),
            const SizedBox(height: Gaps.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Publier sur la page publique'),
              subtitle: Text(
                _published ? 'Les clients voient cet événement.' : 'Brouillon : visible par l\'équipe seulement.',
              ),
              value: _published,
              onChanged: (value) => setState(() => _published = value),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
        AppButton(label: 'Enregistrer', loadingLabel: 'Enregistrement...', onPressed: _save),
      ],
    );
  }
}

/// Date et heure, choisies avec les sélecteurs de la plateforme.
class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.initial,
    this.onClear,
    this.errorText,
  });

  static final _format = DateFormat('EEEE d MMMM yyyy, HH:mm', 'fr');

  final String label;
  final DateTime? value;
  final DateTime? initial;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback? onClear;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final start = value ?? initial ?? DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(start));
    if (time == null) return;
    onChanged(DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(Radii.sm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          prefixIcon: const Icon(Icons.event_outlined, size: 20),
          suffixIcon: value != null && onClear != null
              ? IconButton(tooltip: 'Effacer', icon: const Icon(Icons.close), onPressed: onClear)
              : null,
        ),
        child: Text(value == null ? 'Choisir' : _format.format(value!)),
      ),
    );
  }
}
