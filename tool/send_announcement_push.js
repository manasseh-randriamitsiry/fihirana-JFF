#!/usr/bin/env node
// Sends a push to every phone when the admin writes a new announcement.
//
// The Cloud Functions route needs the paid Blaze plan, which an open source
// project cannot require. This script runs on GitHub Actions instead (free for
// public repositories) and sends through the same FCM HTTP v1 API.
//
// It reads the announcements created since the last run, sends one push per
// announcement to the `announcements` topic, then stores the new marker in
// Firestore so a rerun does not repeat a message.
//
// Needs one environment variable: FIREBASE_SERVICE_ACCOUNT, the JSON key of a
// service account of the Firebase project. Create it in the Firebase console:
// Project settings > Service accounts > Generate new private key.

const crypto = require('crypto');

const PROJECT_ID = process.env.FIREBASE_PROJECT_ID || 'fihirana-jff';
const TOPIC = 'announcements';
const SERVICE_ACCOUNT = process.env.FIREBASE_SERVICE_ACCOUNT;

if (!SERVICE_ACCOUNT) {
  console.error('FIREBASE_SERVICE_ACCOUNT is missing. Add it as a repository secret.');
  process.exit(1);
}

const account = JSON.parse(SERVICE_ACCOUNT);

function base64url(input) {
  return Buffer.from(input)
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

// Signs a JWT and trades it for a short-lived access token. Done by hand so the
// workflow installs nothing and the run stays under a minute.
async function accessToken() {
  const now = Math.floor(Date.now() / 1000);
  const header = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = base64url(
    JSON.stringify({
      iss: account.client_email,
      scope:
        'https://www.googleapis.com/auth/datastore ' +
        'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );
  const signature = crypto
    .createSign('RSA-SHA256')
    .update(`${header}.${claims}`)
    .sign(account.private_key);
  const assertion = `${header}.${claims}.${base64url(signature)}`;

  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!response.ok) {
    throw new Error(`Token request failed: ${response.status} ${await response.text()}`);
  }
  return (await response.json()).access_token;
}

const FIRESTORE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

function plain(field) {
  if (!field) return null;
  if ('stringValue' in field) return field.stringValue;
  if ('timestampValue' in field) return field.timestampValue;
  if ('nullValue' in field) return null;
  return null;
}

async function readMarker(token) {
  const response = await fetch(`${FIRESTORE}/push_state/announcements`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`Marker read failed: ${response.status}`);
  const doc = await response.json();
  return plain(doc.fields?.lastSentAt) ?? null;
}

async function writeMarker(token, isoTime) {
  const response = await fetch(
    `${FIRESTORE}/push_state/announcements?updateMask.fieldPaths=lastSentAt`,
    {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: { lastSentAt: { timestampValue: isoTime } },
      }),
    },
  );
  if (!response.ok) throw new Error(`Marker write failed: ${response.status}`);
}

async function listAnnouncements(token) {
  const response = await fetch(
    `${FIRESTORE}/announcements?orderBy=createdAt%20desc&pageSize=20`,
    { headers: { Authorization: `Bearer ${token}` } },
  );
  if (!response.ok) throw new Error(`Announcement read failed: ${response.status}`);
  const data = await response.json();
  return (data.documents ?? []).map((doc) => {
    const name = doc.name.split('/').pop();
    return {
      id: name,
      title: plain(doc.fields?.title) ?? 'Filazana',
      message: plain(doc.fields?.message) ?? '',
      createdAt: plain(doc.fields?.createdAt),
      expiresAt: plain(doc.fields?.expiresAt),
    };
  });
}

async function sendPush(token, announcement) {
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          topic: TOPIC,
          notification: {
            title: `Filazana vaovao: ${announcement.title}`,
            body: announcement.message,
          },
          data: { type: 'announcement', announcementId: announcement.id },
          android: {
            priority: 'high',
            notification: { channelId: 'announcement_channel', defaultSound: true },
          },
          apns: {
            payload: { aps: { sound: 'default', 'thread-id': 'announcements' } },
          },
        },
      }),
    },
  );
  if (!response.ok) {
    throw new Error(`Send failed for ${announcement.id}: ${response.status} ${await response.text()}`);
  }
}

async function main() {
  const token = await accessToken();
  const runStartedAt = new Date().toISOString();

  // A first run has no marker. Ten minutes back is enough to catch an
  // announcement that was just written, and small enough that nobody gets a
  // message about an announcement from last month.
  const marker = (await readMarker(token)) ??
    new Date(Date.now() - 10 * 60 * 1000).toISOString();

  const candidates = (await listAnnouncements(token)).filter((item) => {
    if (!item.createdAt) return false;
    if (item.createdAt <= marker) return false;
    if (item.expiresAt && item.expiresAt <= runStartedAt) return false;
    return true;
  });

  // Oldest first, so a phone that was off shows the messages in order.
  candidates.sort((a, b) => a.createdAt.localeCompare(b.createdAt));

  for (const announcement of candidates) {
    await sendPush(token, announcement);
    console.log(`Sent: ${announcement.id} - ${announcement.title}`);
  }

  if (candidates.length === 0) {
    console.log('No new announcement.');
  }

  await writeMarker(token, runStartedAt);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
