// Geolocation helper for Flutter web app
window.getLocation = function(successCallback, errorCallback) {
  if (!navigator.geolocation) {
    errorCallback('Geolocation not supported');
    return;
  }

  navigator.geolocation.getCurrentPosition(
    function(position) {
      successCallback({
        latitude: position.coords.latitude,
        longitude: position.coords.longitude,
        accuracy: position.coords.accuracy,
        timestamp: position.timestamp
      });
    },
    function(error) {
      var errorMessage = '';
      switch(error.code) {
        case error.PERMISSION_DENIED:
          errorMessage = 'Location permission denied. Please enable it in browser settings.';
          break;
        case error.POSITION_UNAVAILABLE:
          errorMessage = 'Location information unavailable';
          break;
        case error.TIMEOUT:
          errorMessage = 'Location request timeout';
          break;
        default:
          errorMessage = 'Unknown error getting location';
      }
      errorCallback(errorMessage);
    },
    {
      enableHighAccuracy: true,
      timeout: 10000,
      maximumAge: 0
    }
  );
};
