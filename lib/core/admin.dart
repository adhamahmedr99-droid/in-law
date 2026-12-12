/// Administrator allowlist.
///
/// The same list lives in firestore.rules (`adminUids()`). The rules are the
/// real gate; the app only uses this list to decide whether to show the admin
/// entry at all. Adding an administrator means adding the uid in both places
/// and deploying the rules. Nothing inside the app can make an account an
/// administrator, and no subscription or account type grants it.
const List<String> kAdminUids = <String>['DQIDBR0vHoXjWhxMJr0PtZw3aal1'];

bool isAdminUid(String? uid) => uid != null && kAdminUids.contains(uid);
