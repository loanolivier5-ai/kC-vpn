import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/notification_texts_service.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _textesService = NotificationTextsService();
  final _notifService = NotificationService();
  final _titreCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  TypeNotifKC _type = TypeNotifKC.connexion;
  bool _chargement = true;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _notifService.initialiser();
    _charger();
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    final t = await _textesService.charger(_type);
    if (!mounted) return;
    setState(() {
      _titreCtrl.text = t.titre;
      _messageCtrl.text = t.message;
      _chargement = false;
    });
  }

  Future<void> _enregistrer() async {
    setState(() => _enregistrement = true);
    await _textesService.enregistrer(_type, _titreCtrl.text.trim(), _messageCtrl.text.trim());
    if (!mounted) return;
    setState(() => _enregistrement = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Texte enregistre pour ce type de notification.')),
    );
  }

  Future<void> _envoyerMaintenant() async {
    await _enregistrer();
    switch (_type) {
      case TypeNotifKC.connexion:
        await _notifService.notifierConnexion();
        break;
      case TypeNotifKC.deconnexion:
        await _notifService.notifierDeconnexion();
        break;
      case TypeNotifKC.quotaBas:
      case TypeNotifKC.quotaEpuise:
        await _notifService.verifierSeuils(_type == TypeNotifKC.quotaEpuise ? 100 : 90);
        break;
      case TypeNotifKC.majDisponible:
        await _notifService.notifierMiseAJourDisponible();
        break;
      case TypeNotifKC.infoPromo:
        await _notifService.notifierInfoPromo();
        break;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification envoyee sur cet appareil (apercu).')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Les textes ci-dessous sont envoyes aux utilisateurs selon l evenement. Tant qu aucun echange serveur n est branche, les modifications restent locales a cet appareil admin.',
                style: const TextStyle(color: KCColors.textMuted, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Type de notification', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          DropdownButtonFormField<TypeNotifKC>(
            initialValue: _type,
            items: [for (final t in TypeNotifKC.values) DropdownMenuItem(value: t, child: Text(t.libelle))],
            onChanged: (v) { if (v == null) return; setState(() => _type = v); _charger(); },
          ),
          const SizedBox(height: 16),
          if (_chargement)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else ...[
            TextField(controller: _titreCtrl, decoration: const InputDecoration(labelText: 'Titre')),
            const SizedBox(height: 12),
            TextField(controller: _messageCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Message')),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: _enregistrement ? null : _enregistrer, child: const Text('Enregistrer'))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: _enregistrement ? null : _envoyerMaintenant, child: const Text('Envoyer maintenant'))),
            ]),
          ],
        ],
      ),
    );
  }
}
