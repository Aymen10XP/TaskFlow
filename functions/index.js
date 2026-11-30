const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');

initializeApp();

exports.notifyOnTaskCreated = onDocumentCreated(
  { document: 'users/{userId}/tasks/{taskId}', region: 'europe-west1' },
  async (event) => {
    const { userId, taskId } = event.params;
    const task = event.data?.data();
    if (!task) return;

    const devices = await getFirestore()
      .collection('users').doc(userId).collection('devices').get();
    const tokens = devices.docs.map((doc) => doc.id);
    if (tokens.length === 0) return;

    const title = String(task.title || 'New task').slice(0, 100);
    const staleTokens = [];
    for (let offset = 0; offset < tokens.length; offset += 500) {
      const chunk = tokens.slice(offset, offset + 500);
      const result = await getMessaging().sendEachForMulticast({
        tokens: chunk,
        notification: { title: 'TaskFlow', body: `Task created: ${title}` },
        data: { userId, taskId, type: 'task_created' },
        android: { priority: 'high', notification: { channelId: 'task_updates' } },
        apns: { payload: { aps: { sound: 'default' } } },
      });
      result.responses.forEach((response, index) => {
        if (!response.success && [
          'messaging/invalid-registration-token',
          'messaging/registration-token-not-registered',
        ].includes(response.error?.code)) staleTokens.push(chunk[index]);
      });
    }

    if (staleTokens.length) {
      const batch = getFirestore().batch();
      staleTokens.forEach((token) => batch.delete(
        getFirestore().collection('users').doc(userId).collection('devices').doc(token),
      ));
      await batch.commit();
    }
  },
);
