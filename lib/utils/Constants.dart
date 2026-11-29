class Constants {
  static const String baseUrl =
      "https://chocolate-pheasant-698535.hostingersite.com/api/v1";
  static const String googleMapsAPIkey =
      "AIzaSyC-UaGizRbz4XQ70vLX1N1ouymoblTQ6y0";

  bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }
}
