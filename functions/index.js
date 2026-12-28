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
const {onRequest} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {FieldValue, Timestamp, getFirestore} =
  require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const {
  InterviewRequestError,
  hasInterviewClash,
  studentInviteDecision,
  studentTimeRequest,
  companyTimeDecision,
  cancelInterview,
} = require("./interview_logic");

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

function addInterviewNotification(
  transaction,
  uid,
  {title, route, actorId, actorName, type},
) {
  const ref = getFirestore()
    .collection("users")
    .doc(uid)
    .collection("notifications")
    .doc();
  transaction.set(ref, {
    title,
    route,
    actorId,
    actorName,
    actorPhoto: null,
    type,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
}

function requestDate(value, field) {
  if (typeof value !== "string") {
    throw new InterviewRequestError(400, `A valid ${field} is required.`);
  }
  const milliseconds = Date.parse(value);
  if (!Number.isFinite(milliseconds)) {
    throw new InterviewRequestError(400, `A valid ${field} is required.`);
  }
  return new Date(milliseconds);
}

function profileCanInteract(profile) {
  return profile &&
    profile.banned !== true &&
    profile.accountStatus !== "banned" &&
    !(profile.verificationMethod === "student_card" &&
      profile.verificationStatus !== "verified");
}

function dateFromFirestore(value) {
  return value && typeof value.toDate === "function" ? value.toDate() : null;
}

function assertNoInterviewClash(start, scheduleSnapshots, excludedId) {
  const interviews = scheduleSnapshots.flatMap((snapshot) =>
    snapshot.docs.map((doc) => ({id: doc.id, ...doc.data()})));
  if (hasInterviewClash(start, interviews, excludedId)) {
    throw new InterviewRequestError(
      409,
      "This time overlaps another active interview.",
    );
  }
}

async function lockParticipants(transaction, participantIds) {
  const db = getFirestore();
  const ids = [...new Set(participantIds)].sort();
  const refs = ids.map((uid) =>
    db.collection("interviewScheduleLocks").doc(uid));
  const snapshots = await Promise.all(refs.map((ref) => transaction.get(ref)));
  const scheduleSnapshots = await Promise.all(ids.map((uid) =>
    transaction.get(
      db.collection("interviews").where("companyId", "==", uid),
    )));
  const studentSnapshots = await Promise.all(ids.map((uid) =>
    transaction.get(
      db.collection("interviews").where("studentId", "==", uid),
    )));
  const changedAt = FieldValue.serverTimestamp();
  for (let index = 0; index < refs.length; index += 1) {
    const revision = snapshots[index].exists
      ? Number(snapshots[index].data().revision || 0) + 1
      : 1;
    transaction.set(refs[index], {revision, updatedAt: changedAt});
  }
  return [...scheduleSnapshots, ...studentSnapshots];
}

function requireProfile(snapshot, role) {
  if (!snapshot.exists || snapshot.data().role !== role ||
      !profileCanInteract(snapshot.data())) {
    throw new InterviewRequestError(
      403,
      `This ${role} account cannot manage interviews.`,
    );
  }
  if (role === "client" &&
      ["pending", "rejected"].includes(snapshot.data().companyStatus)) {
    throw new InterviewRequestError(
      403,
      "The company must be approved before managing interviews.",
    );
  }
  return snapshot.data();
}

function profileName(profile) {
  return String(profile.name || "").trim();
}

function companyName(profile) {
  return String(profile.company || "").trim() ||
    profileName(profile);
}

exports.manageInterview = onRequest(
  {region: "us-central1", cors: true},
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({error: "Use POST to manage interviews."});
      return;
    }
    try {
      const authorization = req.get("authorization") || "";
      const match = authorization.match(/^Bearer (.+)$/i);
      if (!match) {
        throw new InterviewRequestError(401, "Sign in to manage interviews.");
      }
      const token = await getAuth().verifyIdToken(match[1]);
      const uid = token.uid;
      const body = req.body || {};
      const db = getFirestore();

      if (body.action === "create") {
        const studentId = String(body.studentId || "");
        const scheduledAt = requestDate(body.scheduledAt, "interview time");
        if (!studentId || studentId === uid || scheduledAt <= new Date()) {
          throw new InterviewRequestError(
            400,
            "Choose a different student and a future interview time.",
          );
        }
        const interviewRef = db.collection("interviews").doc();
        await db.runTransaction(async (transaction) => {
          const companyRef = db.collection("users").doc(uid);
          const studentRef = db.collection("users").doc(studentId);
          const [companySnap, studentSnap] = await Promise.all([
            transaction.get(companyRef),
            transaction.get(studentRef),
          ]);
          const company = requireProfile(companySnap, "client");
          const student = requireProfile(studentSnap, "student");
          const schedules = await lockParticipants(
            transaction,
            [uid, studentId],
          );
          assertNoInterviewClash(scheduledAt, schedules);
          transaction.set(interviewRef, {
            companyId: uid,
            companyName: companyName(company),
            studentId,
            studentName: profileName(student),
            scheduledAt: Timestamp.fromDate(scheduledAt),
            status: "invited",
            requestedAt: null,
            statusBeforeRequest: null,
            reminderSentAt: null,
            createdAt: FieldValue.serverTimestamp(),
            updatedAt: FieldValue.serverTimestamp(),
          });
          addInterviewNotification(transaction, studentId, {
            title: `${companyName(company)} invited you to an interview.`,
            route: "/student_interviews",
            actorId: uid,
            actorName: companyName(company),
            type: "interview_invite",
          });
        });
        res.status(201).json({id: interviewRef.id});
        return;
      }

      const interviewId = String(body.interviewId || "");
      if (!interviewId) {
        throw new InterviewRequestError(400, "An interview ID is required.");
      }
      const interviewRef = db.collection("interviews").doc(interviewId);
      let success = false;
      await db.runTransaction(async (transaction) => {
        const interviewSnap = await transaction.get(interviewRef);
        if (!interviewSnap.exists) {
          throw new InterviewRequestError(404, "Interview not found.");
        }
        const interview = interviewSnap.data();
        const participants = [interview.companyId, interview.studentId];
        if (!participants.includes(uid)) {
          throw new InterviewRequestError(
            403,
            "You are not a participant in this interview.",
          );
        }
        const userSnap = await transaction.get(db.collection("users").doc(uid));
        const role = uid === interview.companyId ? "client" : "student";
        const profile = requireProfile(userSnap, role);
        const schedules = await lockParticipants(transaction, participants);
        const updatedAt = FieldValue.serverTimestamp();

        if (body.action === "respond") {
          if (role !== "student") {
            throw new InterviewRequestError(
              403,
              "Only the invited student can respond.",
            );
          }
          const change = studentInviteDecision(
            interview,
            body.status,
            new Date(),
          );
          if (body.status === "accepted") {
            const scheduledAt = dateFromFirestore(interview.scheduledAt);
            assertNoInterviewClash(scheduledAt, schedules, interviewId);
          }
          transaction.update(interviewRef, {
            ...change,
            updatedAt,
          });
          addInterviewNotification(transaction, interview.companyId, {
            title: `${profileName(profile)} ${body.status} the interview invite.`,
            route: "/company_interviews",
            actorId: uid,
            actorName: profileName(profile),
            type: body.status === "accepted"
              ? "interview_accepted"
              : "interview_declined",
          });
        } else if (body.action === "request_time") {
          if (role !== "student") {
            throw new InterviewRequestError(
              403,
              "Only the invited student can request another time.",
            );
          }
          const requestedAt = requestDate(
            body.requestedAt,
            "requested interview time",
          );
          const change = studentTimeRequest(interview, requestedAt, new Date());
          assertNoInterviewClash(requestedAt, schedules, interviewId);
          transaction.update(interviewRef, {
            ...change,
            requestedAt: Timestamp.fromDate(change.requestedAt),
            updatedAt,
          });
          addInterviewNotification(transaction, interview.companyId, {
            title: `${profileName(profile)} requested another interview time.`,
            route: "/company_interviews",
            actorId: uid,
            actorName: profileName(profile),
            type: "interview_reschedule_requested",
          });
        } else if (body.action === "respond_time") {
          if (role !== "client") {
            throw new InterviewRequestError(
              403,
              "Only the company can respond to a time request.",
            );
          }
          const approve = body.approve;
          const change = companyTimeDecision(interview, approve, new Date());
          if (approve) {
            assertNoInterviewClash(change.scheduledAt, schedules, interviewId);
          }
          transaction.update(interviewRef, {
            ...change,
            ...(approve
              ? {scheduledAt: Timestamp.fromDate(change.scheduledAt)}
              : {}),
            updatedAt,
          });
          addInterviewNotification(transaction, interview.studentId, {
            title: approve
              ? "The company approved your new interview time."
              : "The company declined your new interview time.",
            route: "/student_interviews",
            actorId: uid,
            actorName: companyName(profile),
            type: approve
              ? "interview_reschedule_approved"
              : "interview_reschedule_declined",
          });
        } else if (body.action === "cancel") {
          const change = cancelInterview(interview, uid);
          transaction.update(interviewRef, {
            ...change,
            updatedAt,
          });
          const recipientId = uid === interview.companyId
            ? interview.studentId
            : interview.companyId;
          addInterviewNotification(transaction, recipientId, {
            title: `${profileName(profile)} cancelled the interview.`,
            route: uid === interview.companyId
              ? "/student_interviews"
              : "/company_interviews",
            actorId: uid,
            actorName: role === "client"
              ? companyName(profile)
              : profileName(profile),
            type: "interview_cancelled",
          });
        } else {
          throw new InterviewRequestError(400, "Unknown interview action.");
        }
        success = true;
      });
      res.status(200).json({success});
    } catch (error) {
      const status = Number(error.status) || 500;
      if (status >= 500) console.error("Interview operation failed:", error);
      res.status(status).json({
        error: status >= 500
          ? "Interview could not be updated. Please try again."
          : error.message,
      });
    }
  },
);

exports.sendInterviewReminders = onSchedule(
  {schedule: "every 15 minutes", timeZone: "UTC"},
  async () => {
    const db = getFirestore();
    const now = new Date();
    const windowStart = Timestamp.fromDate(
      new Date(now.getTime() + 23.75 * 60 * 60 * 1000),
    );
    const windowEnd = Timestamp.fromDate(
      new Date(now.getTime() + 24.25 * 60 * 60 * 1000),
    );
    const upcoming = await db.collection("interviews")
      .where("scheduledAt", ">=", windowStart)
      .where("scheduledAt", "<=", windowEnd)
      .get();

    for (const candidate of upcoming.docs) {
      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(candidate.ref);
        if (!snapshot.exists) return;
        const interview = snapshot.data();
        if (interview.status !== "accepted" || interview.reminderSentAt) return;
        const [studentProfileSnap, companyProfileSnap] = await Promise.all([
          transaction.get(db.collection("users").doc(interview.studentId)),
          transaction.get(db.collection("users").doc(interview.companyId)),
        ]);
        const scheduledAt = dateFromFirestore(interview.scheduledAt);
        if (!scheduledAt ||
            scheduledAt < windowStart.toDate() ||
            scheduledAt > windowEnd.toDate()) return;

        const updatedAt = FieldValue.serverTimestamp();
        transaction.update(candidate.ref, {
          reminderSentAt: updatedAt,
          updatedAt,
        });
        if (studentProfileSnap.data()?.interviewRemindersEnabled !== false) {
          addInterviewNotification(transaction, interview.studentId, {
            title: `Reminder: your interview with ${interview.companyName} is in 24 hours.`,
            route: "/student_interviews",
            actorId: interview.companyId,
            actorName: interview.companyName,
            type: "interview_reminder",
          });
        }
        if (companyProfileSnap.data()?.interviewRemindersEnabled !== false) {
          addInterviewNotification(transaction, interview.companyId, {
            title: `Reminder: your interview with ${interview.studentName} is in 24 hours.`,
            route: "/company_interviews",
            actorId: interview.studentId,
            actorName: interview.studentName,
            type: "interview_reminder",
          });
        }
      });
    }
  },
);
