// Talaash push-notification sender (Cloud Functions, 2nd gen).
//
// Trigger: a new document in users/{uid}/notifications — exactly the
// documents the app already writes for applications, messages,
// endorsements, follows, milestones, premium and skill alerts.
// It reads the user's fcmTokens and sends one FCM push per device.
//
// DEPLOYMENT REQUIREMENT (honest status): Cloud Functions need the
// Firebase Blaze (pay-as-you-go) plan. On the free Spark plan this
// file cannot deploy; in-app notifications still work. When Ali
// upgrades:  cd functions && npm install && firebase deploy --only functions
// Free alternative: run this same logic on any always-on backend
// (e.g. a small VPS / Cloud Run) with a service-account key and a
// Firestore listener — no code change to the app is needed.
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();

exports.sendPushOnNotification = onDocumentCreated(
  "users/{uid}/notifications/{notificationId}",
  async (event) => {
    const data = event.data && event.data.data();
    if (!data || !data.title) return;
    const uid = event.params.uid;
    const userSnap = await getFirestore().collection("users").doc(uid).get();
    const tokens = (userSnap.data() && userSnap.data().fcmTokens) || [];
    if (!tokens.length) return;
    const message = {
      tokens,
      notification: {title: "Talaash", body: String(data.title).slice(0, 200)},
      data: {route: data.route || "/notifications"},
    };
    const result = await getMessaging().sendEachForMulticast(message);
    // Drop dead tokens so the list stays clean.
    const dead = [];
    result.responses.forEach((r, i) => {
      if (!r.success && r.error &&
          r.error.code === "messaging/registration-token-not-registered") {
        dead.push(tokens[i]);
      }
    });
    if (dead.length) {
      const {FieldValue} = require("firebase-admin/firestore");
      await getFirestore().collection("users").doc(uid).update({
        fcmTokens: FieldValue.arrayRemove(...dead),
      });
    }
  },
);
