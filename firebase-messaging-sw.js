// Firebase Cloud Messaging service worker (web push).
// Public client config only — same values as lib/firebase_options.dart.
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js');
firebase.initializeApp({
  apiKey: 'AIzaSyBZF5Ga5m7R_vyIdpaEAmN2CRKUZJ2wGN0',
  authDomain: 'talaash-79c42.firebaseapp.com',
  projectId: 'talaash-79c42',
  storageBucket: 'talaash-79c42.firebasestorage.app',
  messagingSenderId: '3742102932',
  appId: '1:3742102932:web:2d5c90ef2788a0d249cb81',
});
const messaging = firebase.messaging();
messaging.onBackgroundMessage((payload) => {
  const title = (payload.notification && payload.notification.title) || 'Talaash';
  self.registration.showNotification(title, {
    body: (payload.notification && payload.notification.body) || '',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  });
});
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const route = (event.notification.data && event.notification.data.route) || '/';
  event.waitUntil(clients.openWindow(route));
});
