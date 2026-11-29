// بيدّي الـ Custom Claim "admin" لإيميل موجود في Firebase Auth.
// الاستخدام:
//   cd functions && npm install
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json   (من Firebase Console > Project settings > Service accounts)
//   node ../tools/set_admin_claim.js admin@fixly.com          # إعطاء
//   node ../tools/set_admin_claim.js admin@fixly.com remove   # سحب
// بعد التنفيذ المستخدم لازم يسجل دخول من جديد (أو التطبيق بيعمل refresh للـ token عند الدخول).
const path = require('path');
const admin = require(path.join(__dirname, '..', 'functions', 'node_modules', 'firebase-admin'));

(async () => {
  const [email, mode] = process.argv.slice(2);
  if (!email) { console.error('Usage: node set_admin_claim.js <email> [remove]'); process.exit(1); }
  admin.initializeApp();
  const user = await admin.auth().getUserByEmail(email);
  const claims = { ...(user.customClaims || {}) };
  if (mode === 'remove') delete claims.admin; else claims.admin = true;
  await admin.auth().setCustomUserClaims(user.uid, claims);
  console.log(`${mode === 'remove' ? 'Removed' : 'Granted'} admin for ${email} (${user.uid})`);
  process.exit(0);
})().catch((e) => { console.error(e); process.exit(1); });
