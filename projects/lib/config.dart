class Config {
  // Android emulator → use 10.0.2.2 (loopback to your PC).
  // Physical device on same network → use your PC's local IP, e.g. http://192.168.x.x:5000
  // Production → your Azure App Service URL
  static const String apiBaseUrl = 'http://10.0.2.2:5000';
}
