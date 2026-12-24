import 'package:firebase_core/firebase_core.dart';

/// Réglages du projet Firebase « duomi ».
///
/// À remplir avec le bloc `firebaseConfig` donné par la console Firebase
/// (Paramètres du projet → Vos applications → Web). Ces valeurs ne sont pas
/// secrètes : la protection des données vient des règles (firestore.rules).
/// Tant que apiKey est vide, l'appli tourne en mode démonstration.
const _prod = FirebaseOptions(
  apiKey: 'AIzaSyATb63uPB8vTpDO16NylvGlZhoULBbtGj4',
  authDomain: 'duomi-58851.firebaseapp.com',
  projectId: 'duomi-58851',
  storageBucket: 'duomi-58851.firebasestorage.app',
  messagingSenderId: '549288763957',
  appId: '1:549288763957:web:051e6b4088bc79ee1d477c',
);

/// Pour les tests : `flutter build web --dart-define=EMULATOR=true` utilise
/// l'émulateur Firebase local au lieu du vrai serveur.
const useEmulator = bool.fromEnvironment('EMULATOR');

const _emulator = FirebaseOptions(
  apiKey: 'demo-key',
  projectId: 'demo-duomi',
  messagingSenderId: '1',
  appId: '1:1:web:1',
);

FirebaseOptions get firebaseOptions => useEmulator ? _emulator : _prod;
/// DEMO=true : appli sans serveur, partenaire simulé (pour les tests).
bool get firebaseReady => firebaseOptions.apiKey.isNotEmpty && !const bool.fromEnvironment('DEMO');

/// L'adresse de l'appli en ligne, ajoutée au message d'invitation (vide tant qu'elle n'est pas publiée).
const appUrl = 'https://duomi-app.github.io/duomi/';
