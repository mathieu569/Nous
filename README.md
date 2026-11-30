# Nous (v0.3, synchronisée via Supabase)

Compteur de jours, vos deux bulles (photo + état), stories dessinées, événements.
Tout est partagé entre vos deux téléphones.

## Mise à jour depuis la v0.2

1. Supabase > SQL Editor > New query : colle tout `supabase.sql`, puis Run (une seule fois).
2. Authentication > Sign In / Providers > Email : "Confirm email" doit être désactivé.
3. GitHub : Add file > Upload files, glisse `pubspec.yaml`, `supabase.sql` et le dossier `lib` complet.
4. GitHub : ouvre `.github/workflows/build.yml`, crayon, et ajoute dans la tâche `android`, juste après
   l'étape "Générer les fichiers Android", l'étape "Autoriser Internet" (voir le fichier `build.yml` du zip).
5. Commit : le build repart tout seul.

## Premier usage

1. Toi (iPhone, lien web) : créer un compte (email + mot de passe), écrire ton prénom, "Créer notre espace".
2. Un code de 6 caractères s'affiche sur l'accueil.
3. Elle (APK Android) : créer son compte, son prénom, entrer le code, "Rejoindre".
4. Dès que vous êtes deux, vos bulles et stories se synchronisent.

## Notes

- Sur iPhone, Safari et l'icône "écran d'accueil" ont chacun leur propre session : reconnecte-toi une fois.
- Tirer l'écran vers le bas force une actualisation.
