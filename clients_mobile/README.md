# clients_mobile : application des clients de Mika

Application publique, sans compte : le client voit le bar et ses soirées publiées, puis demande une réservation.
Le bar la reçoit en direct dans l'application de gestion (`frontend/`, écran **Réservations**), rappelle le client
et la confirme.

API utilisée : `/api/v1/public/...` (voir la section 19 du README principal).

```bash
flutter run --dart-define=API_URL=http://<serveur>:8020   # Android, iOS
flutter build web --dart-define=API_URL=https://<serveur>   # sans API_URL : même adresse que la page
flutter test
```

- Une page web servie depuis un autre domaine que l'API doit être ajoutée à `CORS_ORIGINS` (`.env`).
- Thème « comptoir de nuit » : `lib/theme.dart` (mêmes couleurs que l'application de gestion).
- Illustrations dessinées et animées : `lib/illustrations.dart` (fixes si l'appareil demande moins d'animations).
- Police des titres : Fraunces, licence libre (`assets/fonts/Fraunces-OFL.txt`).
