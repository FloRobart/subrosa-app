/// FlorAccess did not delete the account: it refused the request or could not be
/// reached. The account still exists, and the device stays logged in to try again.
class AccountDeletionException implements Exception {
  const AccountDeletionException();
}
