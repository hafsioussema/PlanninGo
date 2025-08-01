class AppConfig {
  // Backend API base URL
  static const String apiBaseUrl = 'http://localhost:3000'; // Replace with your backend URL
  
  // Base URL for uploads (images, etc.)
  static const String uploadsUrl = 'http://localhost:3000/uploads/';
  
  // Events API URL
  static const String eventsApiUrl = '$apiBaseUrl/api/activities';
  
  // Other configuration constants can be added here
  static const String appName = 'PlanninGo';
}
