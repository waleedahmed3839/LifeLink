# Optional Android push sender

Dashboard updates, live GPS, local notifications and timers all work without this process. Only enable it for a controlled demo with participants who opt in. This trusted backend process has access to the SOS collection. Run one instance on a trusted machine. Running it can send real push notifications and incur Firebase reads.

1. On a trusted server configure Application Default Credentials with Firestore access and permission to send FCM messages. Never package credentials with Flutter or put them in the project folder.
2. Use Node 20 or newer. In this directory run npm install and npm test. These tests use no live credentials or sends.
3. For actual delivery, set LIFELINK_PROJECT to the Firebase project ID and LIFELINK_ENABLE_DELIVERY to yes. Start npm start before making the demo request. Stop it with Ctrl+C after the demonstration. Set aside time to test this separately.
4. On both phones select Profile → Notifications → Remote push and grant permission. Choose Go online on the responder phone. The approximate area registration is used for up to 30 minutes. Go offline clears it when the server is reachable. The last registered phone for each account receives updates. Toggle remote push off then on again if the device token changes. Turn it off after the demo to delete the registration.
5. This process handles new updates while running. Delivery is best effort. It has no durable replay, and local alerts may also appear if enabled. It does not dispatch emergency services. Keep both dashboards open during the demo.
