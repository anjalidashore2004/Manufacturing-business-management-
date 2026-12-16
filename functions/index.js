
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();
const messaging = getMessaging();

exports.sendChatNotification = onDocumentCreated(
  "conversations/{conversationId}/messages/{messageId}",
  async (event) => {
    const messageData = event.data?.data();

    if (!messageData) {
      console.log("No message data found.");
      return;
    }

    const receiverId = messageData.receiverId;
    const senderId = messageData.senderId;
    const messageText = messageData.text || "You received a new message.";
    const conversationId = event.params.conversationId;

    if (!receiverId || !senderId || receiverId === senderId) {
      console.log("Invalid sender or receiver.");
      return;
    }

    try {
      // Get receiver's Firebase Installation IDs.
      const receiverDoc = await db
        .collection("users")
        .doc(receiverId)
        .get();

      if (!receiverDoc.exists) {
        console.log("Receiver profile not found.");
        return;
      }

      const fids = receiverDoc.data()?.fcmInstallationIds || [];

      if (fids.length === 0) {
        console.log("Receiver has no registered devices.");
        return;
      }

      // Get sender's name.
      const senderDoc = await db
        .collection("users")
        .doc(senderId)
        .get();

      const senderName = senderDoc.data()?.name || "Someone";

      // Send notification to every registered device.
      const results = await Promise.allSettled(
        [...new Set(fids)].map((fid) =>
          messaging.send({
            fid: fid,
            notification: {
              title: `New message from ${senderName}`,
              body: messageText.substring(0, 150),
            },
            data: {
              type: "chat",
              conversationId: conversationId,
              senderId: senderId,
              senderName: senderName,
            },
            webpush: {
              notification: {
                icon: "/icons/Icon-192.png",
              },
            },
          })
        )
      );

      results.forEach((result, index) => {
        if (result.status === "fulfilled") {
          console.log("Notification sent:", result.value);
        } else {
          console.error(
            `Notification failed for device ${index}:`,
            result.reason
          );
        }
      });
    } catch (error) {
      console.error("Chat notification error:", error);
    }
  }
);
