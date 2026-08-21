# Manquements Taxi

Audit et mise à jour du 8 juin 2026.

## Validation backend réalisée

Validé le 8 juin 2026 avec les comptes de test documentés :

- connexion HTTPS passager : succès ;
- connexion HTTPS chauffeur avec rôle `DRIVER` : succès ;
- WebSocket WSS passager : connexion et événement `CONN_OK` reçus ;
- profil `/account/me` : succès ;
- estimation multi-classes : succès ;
- historique et statistiques passager : succès ;
- chauffeurs proches, destinations récentes et adresses sauvegardées : succès ;
- statistiques, revenus et heatmap chauffeur : succès ;
- reverse geocoding : succès après un premier timeout transitoire.

Le parcours E2E matching entre deux appareils n'a pas été exécuté.

## MANQUEMENT #1

- Module : Backend public
- Fichier : configuration externe
- Type : API manquante / disponibilité
- Description : le backend public répond et les endpoints REST principaux ainsi que la connexion WSS ont été validés. Le matching E2E passager/chauffeur, la reconnexion pendant course et le cycle complet démarrer/terminer n'ont pas été exécutés avec deux appareils.
- Impact : Bloquant pour déclarer les parcours prêts pour recette.
- Suggestion : exécuter les tests E2E avec deux comptes réels PASSENGER/DRIVER et conserver les réponses contractuelles anonymisées.

## MANQUEMENT #2

- Module : Taxi Chauffeur
- Fichier : `lib/modules/b2_taxi/presentation/screens/driver_home_screen.dart`
- Type : UX bloquante
- Description : l'écran chauffeur permet maintenant de démarrer et terminer avec attente WebSocket et fallback REST idempotent, mais ce cycle n'a pas encore été validé contre une vraie course à deux appareils.
- Impact : Bloquant.
- Suggestion : valider le cycle avec deux appareils puis afficher explicitement `creditedAmount` et `commission` retournés par le serveur.

## MANQUEMENT #3

- Module : Taxi Passager
- Fichier : `lib/modules/b2_taxi/presentation/screens/driver_matching_screen.dart`
- Type : Donnée absente
- Description : le contrat `RIDE_MATCHED.driver` documente un objet vide et ne garantit pas explicitement la présence du téléphone, de la plaque ou du modèle.
- Impact : Majeur.
- Suggestion : formaliser le schéma backend. L'application masque désormais le bouton d'appel lorsque le téléphone est absent.

## MANQUEMENT #4

- Module : Architecture
- Fichier : `lib/UI`, `lib/Core/ProviderModels`, `lib/modules/b2_taxi`
- Type : Doublon d'architecture
- Description : l'ancien parcours Taxi et le parcours modulaire coexistent toujours.
- Impact : Majeur.
- Suggestion : retirer le legacy après validation E2E du parcours modulaire afin d'éviter deux comportements réseau différents.

## MANQUEMENT #5

- Module : Erreurs réseau
- Fichier : plusieurs providers et écrans Taxi
- Type : UX bloquante
- Description : certains anciens `catch (_) {}` restent présents et n'affichent pas encore de retour utilisateur.
- Impact : Majeur.
- Suggestion : migrer chaque écran vers des états explicites `loading`, `success`, `empty`, `error`.

## MANQUEMENT #6

- Module : Tests
- Fichier : `test/`
- Type : Comportement indéfini
- Description : aucun test E2E avec deux appareils/comptes et aucun test d'intégration backend n'est disponible dans le dépôt.
- Impact : Bloquant pour la recette.
- Suggestion : couvrir login/refresh, matching, annulation, démarrage, fin, reconnexion et restauration `ACTIVE_RIDE_STATE`.

## Corrections réalisées

- URLs de production HTTPS/WSS centralisées, sans IP directe.
- Tokens déplacés vers `flutter_secure_storage`.
- Client Dio central avec timeouts et refresh token mutex.
- Socket Taxi unique, attente de `CONN_OK`, PING/PONG et reconnexion exponentielle.
- Reset de mot de passe raccordé à l'API avec `purpose=reset_pwd`.
- Matching passager hydrate maintenant le provider de suivi.
- Le suivi passager utilise un fallback REST si les positions WebSocket cessent.
- Bouton d'appel masqué si le téléphone chauffeur est absent.
- Revenus chauffeur ne sont plus augmentés localement à l'acceptation.
- Accès chauffeur/backoffice contrôlés selon le rôle de session.
