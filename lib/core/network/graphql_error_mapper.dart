import 'dart:io';

import 'package:graphql/client.dart';

import 'remote_exception.dart';

RemoteException mapOperationException(OperationException e) {
  final link = e.linkException;

  if (link is HttpLinkServerException) {
    final code = link.response.statusCode;
    if (code == 429) {
      final seconds = int.tryParse(link.response.headers['retry-after'] ?? '');
      return RateLimitedException(
        retryAfter: seconds == null ? null : Duration(seconds: seconds),
      );
    }
    return ServerErrorException(code);
  }
  if (link is NetworkException || link?.originalException is SocketException) {
    return const NoNetworkException();
  }
  if (link != null) return const ServerErrorException(null);

  return GraphQLQueryException(e.graphqlErrors.map((g) => g.message).toList());
}
