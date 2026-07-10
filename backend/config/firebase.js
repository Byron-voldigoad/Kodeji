const admin = require('firebase-admin');
const path = require('path');

try {
  // Load the downloaded service account key
  const serviceAccount = require(path.join(__dirname, '../firebase-service-account.json'));
  
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
  console.log('Firebase Admin SDK initialized successfully.');
} catch (error) {
  console.error('Warning: Failed to initialize Firebase Admin SDK. Push notifications will be disabled.', error.message);
}

module.exports = admin;