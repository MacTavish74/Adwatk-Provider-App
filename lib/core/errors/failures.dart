abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class UnauthorizedRoleFailure extends Failure {
  const UnauthorizedRoleFailure()
      : super('Access denied. This app is for shop workers only.');
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}
