// Central configuration. Change USE_MOCK to false once the Flask backend is running.
window.CONFIG = {
  // true  = use the in-browser fake backend (js/mock.js), no server needed
  // false = call the real backend at API_BASE
  USE_MOCK: true,

  // Relative path works in production (CloudFront routes /api/* to the load balancer).
  // For local testing against Flask use e.g. 'http://localhost:5000/api'
  API_BASE: '/api',

  MAX_UPLOAD_MB: 5,
  ALLOWED_TYPES: ['image/jpeg', 'image/png', 'image/gif', 'image/webp'],
  MAX_CAPTION: 140
};
