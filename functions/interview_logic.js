const durationMs = 60 * 60 * 1000;
const activeStatuses = new Set([
  "invited",
  "accepted",
  "reschedule_requested",
]);

class InterviewRequestError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function toDate(value) {
  if (value instanceof Date) return value;
  if (value && typeof value.toDate === "function") return value.toDate();
  return null;
}

function overlapsInterview(start, otherStart) {
  return start.getTime() < otherStart.getTime() + durationMs &&
    otherStart.getTime() < start.getTime() + durationMs;
}

function hasInterviewClash(start, interviews, excludedId) {
  return interviews.some((interview) => {
    if (interview.id === excludedId ||
        !activeStatuses.has(interview.status)) return false;
    return [
      toDate(interview.scheduledAt),
      toDate(interview.requestedAt),
    ].some((otherStart) =>
      otherStart && overlapsInterview(start, otherStart));
  });
}

function studentInviteDecision(interview, status, now) {
  if (interview.status !== "invited" ||
      !["accepted", "declined"].includes(status)) {
    throw new InterviewRequestError(
      409,
      "This invite can no longer be changed.",
    );
  }
  if (status === "accepted") {
    const scheduledAt = toDate(interview.scheduledAt);
    if (!scheduledAt || scheduledAt <= now) {
      throw new InterviewRequestError(
        409,
        "This interview time has already passed.",
      );
    }
  }
  return {status};
}

function studentTimeRequest(interview, requestedAt, now) {
  if (!["invited", "accepted"].includes(interview.status)) {
    throw new InterviewRequestError(
      409,
      "A new time cannot be requested for this interview.",
    );
  }
  if (requestedAt <= now) {
    throw new InterviewRequestError(400, "Choose a future interview time.");
  }
  return {
    status: "reschedule_requested",
    requestedAt,
    statusBeforeRequest: interview.status,
  };
}

function companyTimeDecision(interview, approve, now) {
  if (interview.status !== "reschedule_requested") {
    throw new InterviewRequestError(
      409,
      "This interview has no pending time request.",
    );
  }
  if (typeof approve !== "boolean") {
    throw new InterviewRequestError(
      400,
      "Choose whether to approve the proposed time.",
    );
  }
  const previousStatus = interview.statusBeforeRequest;
  if (!["invited", "accepted"].includes(previousStatus)) {
    throw new InterviewRequestError(
      409,
      "The previous interview status is invalid.",
    );
  }
  const requestedAt = toDate(interview.requestedAt);
  if (approve && (!requestedAt || requestedAt <= now)) {
    throw new InterviewRequestError(
      409,
      "The proposed interview time has passed.",
    );
  }
  return {
    status: approve ? "accepted" : previousStatus,
    ...(approve ? {scheduledAt: requestedAt} : {}),
    requestedAt: null,
    statusBeforeRequest: null,
  };
}

function cancelInterview(interview, actorId) {
  if (![interview.companyId, interview.studentId].includes(actorId)) {
    throw new InterviewRequestError(
      403,
      "Only an interview participant can cancel it.",
    );
  }
  if (!activeStatuses.has(interview.status)) {
    throw new InterviewRequestError(
      409,
      "This interview can no longer be cancelled.",
    );
  }
  return {status: "cancelled", cancelledBy: actorId};
}

module.exports = {
  InterviewRequestError,
  hasInterviewClash,
  studentInviteDecision,
  studentTimeRequest,
  companyTimeDecision,
  cancelInterview,
};
