import 'package:firebase_core/firebase_core.dart';

/// Web config for the Firebase project in-law-566d4 (Spark plan).
/// These values identify the project; they are not secrets. Access is
/// controlled by Firebase security rules, not by hiding this config.
const firebaseWebOptions = FirebaseOptions(
  apiKey: 'AIzaSyCbVUGg3UO-j70jpRCw9vZ_XMzoOHpoVQo',
  authDomain: 'in-law-566d4.firebaseapp.com',
  projectId: 'in-law-566d4',
  storageBucket: 'in-law-566d4.firebasestorage.app',
  messagingSenderId: '1065607154301',
  appId: '1:1065607154301:web:3b664d2b5e82779e523f14',
);

/// There is no Cloud Storage bucket: Storage needs the Blaze plan and billing is
/// not approved. Profile photos and covers therefore live in Firestore as
/// compressed images (see features/profile/profile_media.dart). Uploading files
/// and documents (a CV, a scanned paper) still needs paid Storage and stays
/// labelled as unavailable wherever it would appear.
