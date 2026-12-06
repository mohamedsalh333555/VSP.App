/// Only the deletion RPC can confirm that the account was deleted.
bool accountDeletionWasConfirmed(Object? response) =>
    response is Map && response['success'] == true;
