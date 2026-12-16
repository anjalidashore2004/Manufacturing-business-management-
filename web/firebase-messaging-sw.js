
importScripts(
  'https://www.gstatic.com/firebasejs/13.1.0/firebase-app-compat.js'
);

importScripts(
  'https://www.gstatic.com/firebasejs/13.1.0/firebase-messaging-compat.js'
);

firebase.initializeApp({
  apiKey: 'AIzaSyDX4mRfqWU55bVO7n_Tt96zrSQmQeIDlCQ',
  appId: '1:380312989735:web:c465b66cf92c278aec5e02',
  messagingSenderId: '380312989735',
  projectId: 'osswal-business-management',
  authDomain: 'osswal-business-management.firebaseapp.com',
  storageBucket: 'osswal-business-management.firebasestorage.app',
  measurementId: 'G-W1CJKBDFDZ',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log(
    '[firebase-messaging-sw.js] Background message:',
    payload
  );

  const notificationTitle =
    payload.notification?.title || 'Osswal New Message';

  const notificationOptions = {
    body: payload.notification?.body || 'You have a new message.',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };

  return self.registration.showNotification(
    notificationTitle,
    notificationOptions
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  event.waitUntil(
    clients.openWindow('/')
  );
});
