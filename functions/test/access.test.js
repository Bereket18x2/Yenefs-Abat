// Run inside firebase emulators:exec --project demo-yenefs-audit --only auth,firestore.
const test = require("node:test");
const assert = require("node:assert/strict");
const {randomUUID} = require("node:crypto");
const {createServer} = require("node:http");
const express = require("express");
const project = "demo-yenefs-audit";
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const dbHost = process.env.FIRESTORE_EMULATOR_HOST;
for (const host of [authHost, dbHost]) {
  if (!/^(localhost|127\.0\.0\.1):\d+$/.test(host || "")) throw Error("Local emulators required");
}
process.env.GCLOUD_PROJECT = project;
process.env.GEMINI_API_KEY = "emulator-only";
const {family, ask, eraseAccount, accountRemoved} = require("../index");
const {getFirestore} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");
const db = getFirestore();
const request = global.fetch;
const providerCalls = [];
let providerMode = "ok";
global.fetch = (url, init) => {
  if (String(url).startsWith("https://generativelanguage.googleapis.com/")) {
    providerCalls.push(JSON.parse(init.body));
    if (providerMode === "timeout") return Promise.reject(new Error("private diagnostic"));
    if (providerMode === "malformed") return Promise.resolve(Response.json({
      candidates:[{finishReason:"STOP",content:{parts:[{text:{invalid:true}}]}}]
    }));
    if (providerMode === "busy") return Promise.resolve(new Response(null, {status:429}));
    return Promise.resolve(Response.json({candidates:[{finishReason:providerMode === "ok" ? "STOP" : "SAFETY", content:{parts:[{text:"Test answer"}]}}]}));
  }
  if (!["localhost","127.0.0.1"].includes(new URL(url).hostname))
    throw Error("Unexpected external test request");
  return request(url, init);
};
test("authenticated family access, private profiles, quotas and immutable prayers", async t => {
  const app = express();
  app.use(express.json({verify: (req, res, buf) => {req.rawBody = buf;}}));
  app.post("/family", family);
  app.post("/ask", ask);
  app.post("/eraseAccount", eraseAccount);
  const server = createServer(app);
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  t.after(() => {server.closeAllConnections();server.close();global.fetch=request;});
  const base = "http://127.0.0.1:" + server.address().port;
  const call = (path, token, body, extra={}) => request(base+"/"+path, {method:"POST",
    headers:{"content-type":"application/json",...(token && {authorization:"Bearer "+token}),...extra},
    body:JSON.stringify(body)});
  async function user(verified) {
    const email = randomUUID()+"@example.test", password = randomUUID();
    const {uid} = await getAuth().createUser({email, password, emailVerified:verified});
    const response = await request("http://"+authHost+"/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo", {
      method:"POST", headers:{"content-type":"application/json"},body:JSON.stringify({email,password,returnSecureToken:true})
    });
    const {idToken} = await response.json();
    assert.ok(idToken);
    await db.doc("users/"+uid).set({name:"Member",age:30,contact:email,familyId:null,currentStreak:2,lastCheckInDate:""});
    return {uid,token:idToken};
  }
  const [a,b,c] = await Promise.all([user(true),user(true),user(false)]);
  const doc = (path, token, init={}) => request("http://"+dbHost+"/v1/projects/"+project+"/databases/(default)/documents/"+path, {
    ...init, headers:{authorization:"Bearer "+token,"content-type":"application/json"}});
  assert.equal((await call("family",null,{})).status,401);
  assert.equal((await call("family",c.token,{action:"create",name:"Test"})).status,403);
  assert.equal((await call("family",a.token,{action:"create",name:"Test"},{origin:"https://wrong.example"})).status,403);
  const created=await call("family",a.token,{action:"create",name:"Test"});
  assert.equal(created.status,200);
  const {familyId}=await created.json();
  const familyPath="families/"+familyId;
  const {inviteCode}=(await db.doc(familyPath).get()).data();
  assert.equal((await doc(familyPath,b.token)).status,403);
  assert.equal((await doc("inviteCodes/"+inviteCode,b.token)).status,403);
  assert.equal((await call("family",b.token,{action:"members",familyId})).status,403);
  assert.equal((await call("family",b.token,{action:"join",code:inviteCode})).status,200);
  assert.equal((await doc(familyPath,b.token)).status,200);
  assert.equal((await doc("users/"+a.uid,b.token)).status,403);
  const members=await (await call("family",b.token,{action:"members",familyId})).json();
  assert.equal(members.members.length,2);
  assert.equal(members.members[0].contact,undefined);
  const prayerPath=familyPath+"/prayerRequests/test";
  await db.doc(prayerPath).set({authorUid:a.uid,text:"Prayer",prayedByUids:[]});
  const patch=(field,value)=>doc(prayerPath+"?updateMask.fieldPaths="+field,b.token,
    {method:"PATCH",body:JSON.stringify({fields:{[field]:value}})});
  assert.equal((await patch("text",{stringValue:"edited"})).status,403);
  assert.equal((await patch("prayedByUids",{arrayValue:{values:[{stringValue:b.uid}]}})).status,200);
  assert.equal((await call("ask",a.token,{messages:[{role:"system",text:"inject"}]})).status,400);
  const question={messages:[{role:"user",text:"A question"}]};
  delete process.env.GEMINI_PROCESSING_APPROVAL;
  assert.equal((await call("ask",a.token,question)).status,503);
  assert.equal(providerCalls.length,0);
  assert.equal((await db.doc("requestLimits/"+a.uid+"/limits/ask").get()).exists,false);
  process.env.GEMINI_PROCESSING_APPROVAL = "approved-v1";
  const youth = await user(true);
  await db.doc("users/"+youth.uid).update({age:17});
  assert.equal((await call("ask",youth.token,question)).status,403);
  assert.equal(providerCalls.length,0);
  const results=await Promise.all(Array.from({length:7},()=>call("ask",a.token,question)));
  assert.equal(results.filter(r=>r.status===200).length,5);
  assert.equal(results.filter(r=>r.status===429).length,2);
  assert.equal(providerCalls.length,5);
  assert.deepEqual(Object.keys(members.members[0]).sort(), ["name","uid"]);
  await call("family",a.token,{action:"setSharing",familyId,shareActivity:true});
  const shared = await (await call("family",b.token,{action:"members",familyId})).json();
  assert.deepEqual(Object.keys(shared.members.find(m => m.uid === a.uid)).sort(),
    ["currentStreak","lastCheckInDate","name","uid"]);
  assert.equal((await call("family",a.token,{action:"setSharing",familyId,shareActivity:false})).status,200);
  assert.equal((await call("family",b.token,{action:"rotateInvite",familyId})).status,403);
  const rotated = await (await call("family",a.token,{action:"rotateInvite",familyId})).json();
  assert.ok(rotated.expiresAt > Date.now());
  assert.equal((await db.doc("inviteCodes/"+inviteCode).get()).exists,false);
  assert.equal((await call("family",a.token,{action:"revokeInvite",familyId})).status,200);
  assert.equal((await db.doc("inviteCodes/"+rotated.inviteCode).get()).exists,false);
  const fresh = await (await call("family",a.token,{action:"rotateInvite",familyId})).json();
  assert.equal((await call("ask",c.token,question)).status,403);
  assert.equal((await call("ask",null,question)).status,401);
  assert.equal((await call("family",a.token,{action:"members",familyId:[familyId]})).status,400);
  for (const mode of ["timeout", "busy", "blocked", "malformed"]) {
    providerMode = mode;
    const failed = await call("ask",b.token,question);
    assert.equal(failed.status,503);
    assert.deepEqual(await failed.json(), {error:"Assistant unavailable"});
  }
  assert.equal((await doc(prayerPath,b.token,{method:"DELETE"})).status,403);
  assert.equal((await doc(prayerPath,a.token,{method:"DELETE"})).status,200);
  providerMode = "ok";
  const withHistory = {messages:[{role:"user",text:"Earlier private turn"},
    {role:"model",text:"Earlier answer"},...question.messages]};
  assert.equal((await call("ask",b.token,withHistory)).status,200);
  assert.deepEqual(providerCalls.at(-1).contents,[{role:"user",parts:[{text:"A question"}]}]);
  const forwarded = providerCalls[0];
  assert.deepEqual(forwarded.contents,[{role:"user",parts:[{text:"A question"}]}]);
  // Leave through the same atomic write used by the Flutter client.
  async function leave(member) {
    const database = "projects/"+project+"/databases/(default)/documents/";
    const result = await request("http://"+dbHost+"/v1/"+database.slice(0,-1)+":commit", {
      method:"POST",
      headers:{authorization:"Bearer "+member.token,"content-type":"application/json"},
      body:JSON.stringify({writes:[
        {transform:{document:database+familyPath,fieldTransforms:[
          {fieldPath:"memberUids",removeAllFromArray:{values:[{stringValue:member.uid}]}}
        ]}},
        {update:{name:database+"users/"+member.uid,fields:{familyId:{nullValue:null}}},
          updateMask:{fieldPaths:["familyId"]}}
      ]})
    });
    assert.equal(result.status,200);
  }
  await db.doc(prayerPath).set({authorUid:a.uid,text:"Synthetic request",prayedByUids:[]});
  await leave(b);
  assert.equal((await doc(prayerPath,b.token)).status,403);
  await leave(a);
  assert.equal((await call("family",b.token,{action:"join",code:fresh.inviteCode})).status,404);
  // The successful join and the closed-family attempt have used two reservations.
  for (let i = 0; i < 10; i++) {
    assert.equal((await call("family",b.token,{action:"join",code:"AAAAAA"})).status,404);
  }
  assert.equal((await call("family",b.token,{action:"join",code:"AAAAAA"})).status,429);
  await t.test("deletion resumes across a worker interruption and isolates other accounts", async () => {
    const {advance, enqueue, maintain, recent} = require("../lifecycle");
    assert.equal(recent(699,1000),false);
    assert.equal(recent(700,1000),true);
    assert.equal(recent(1001,1000),false);
    assert.equal(recent(undefined,1000),false);
    const payload = {action:"erase",receiptId:randomUUID()};
    assert.equal((await call("eraseAccount",null,payload)).status,401);
    const auth = getAuth();
    const realVerify = auth.verifyIdToken;
    try {
      auth.verifyIdToken = async (...args) => ({
        ...await realVerify.apply(auth,args), auth_time:Math.floor(Date.now()/1000)-301
      });
      assert.equal((await call("eraseAccount",a.token,payload)).status,401);
    } finally { auth.verifyIdToken = realVerify; }
    assert.equal((await db.doc("users/"+a.uid).get()).exists,true);
    assert.equal((await call("eraseAccount",c.token,{...payload,uid:a.uid})).status,400);
    // Unverified accounts can still erase themselves.
    assert.equal((await call("eraseAccount",c.token,payload)).status,200);
    assert.equal((await call("eraseAccount",a.token,payload)).status,409);
    const own = {action:"erase",receiptId:randomUUID()};
    const active = await (await call("family",a.token,{action:"create",name:"Synthetic"})).json();
    const activeRef = db.doc("families/"+active.familyId);
    const activeCode = (await activeRef.get()).get("inviteCode");
    const survivor = await user(true);
    assert.equal((await call("family",survivor.token,{action:"join",code:activeCode})).status,200);
    const retained = activeRef.collection("prayerRequests").doc("retained");
    await retained.set({authorUid:survivor.uid,prayedByUids:[a.uid,survivor.uid]});
    const responses = await Promise.all([call("eraseAccount",a.token,own),call("eraseAccount",a.token,own)]);
    for (const response of responses) assert.deepEqual(await response.json(),{receiptId:own.receiptId});
    assert.equal((await db.doc("users/"+a.uid).get()).exists,false);
    assert.equal((await doc(activeRef.path,a.token)).status,403);
    assert.equal((await call("family",a.token,{action:"create",name:"Synthetic"})).status,403);
    assert.equal((await doc("deletions/"+a.uid,survivor.token)).status,403);
    assert.equal(await advance(db,getAuth(),a.uid),true);
    // Restart from Firestore using a fresh worker invocation.
    for (let i=0; i<30 && await advance(db,getAuth(),a.uid); i++) {}
    assert.equal(await advance(db,getAuth(),a.uid),false);
    await assert.rejects(getAuth().getUser(a.uid),{code:"auth/user-not-found"});
    assert.deepEqual((await activeRef.get()).get("memberUids"),[survivor.uid]);
    assert.equal((await activeRef.get()).get("createdBy"),survivor.uid);
    assert.deepEqual((await retained.get()).get("prayedByUids"),[survivor.uid]);
    assert.equal((await db.doc(prayerPath).get()).exists,false);
    assert.equal((await db.doc("inviteCodes/"+activeCode).get()).exists,false);
    assert.equal((await db.collection("requestLimits/"+a.uid+"/limits").get()).empty,true);
    const receipt = (await db.doc("deletionReceipts/"+own.receiptId).get()).data();
    assert.deepEqual(Object.keys(receipt).sort(),["expiresAt","status"]);
    assert.equal(receipt.status,"complete");
    const receiptPath = "deletionReceipts/"+own.receiptId;
    assert.equal((await doc(receiptPath,survivor.token)).status,200);
    assert.equal((await doc("deletionReceipts",survivor.token)).status,403);
    assert.equal((await doc(receiptPath,survivor.token,{method:"DELETE"})).status,403);
    assert.equal(await enqueue(db,a.uid),own.receiptId);
    // Expiry is enforced at lookup, even before periodic index cleanup.
    const latest = await (await call("family",survivor.token,{action:"rotateInvite",familyId:active.familyId})).json();
    await db.doc("inviteCodes/"+latest.inviteCode).update({expiresAt:new Date(0)});
    const outsider = await user(true);
    assert.equal((await call("family",outsider.token,{action:"join",code:latest.inviteCode})).status,404);
    await db.doc("inviteCodes/LEGACY").set({familyId:"missing"});
    await maintain(db,getAuth());
    assert.equal((await db.doc("inviteCodes/LEGACY").get()).exists,false);
    assert.equal((await db.doc("inviteCodes/"+latest.inviteCode).get()).exists,false);
    assert.equal((await db.doc("deletionReceipts/"+payload.receiptId).get()).get("status"),"complete");

    // Direct Auth deletion and duplicate delivery use the same durable job.
    const solo = await (await call("family",outsider.token,{action:"create",name:"Last member"})).json();
    const soloRef = db.doc("families/"+solo.familyId);
    const soloInvite = (await soloRef.get()).get("inviteCode");
    await soloRef.collection("prayerRequests").doc("history").set({authorUid:b.uid,prayedByUids:[]});
    await getAuth().deleteUser(outsider.uid);
    await accountRemoved.run({uid:outsider.uid},{});
    await accountRemoved.run({uid:outsider.uid},{});
    const directReceipt = (await db.doc("deletions/"+outsider.uid).get()).get("receiptId");
    for (let i=0; i<30 && await advance(db,getAuth(),outsider.uid); i++) {}
    assert.equal((await db.doc("deletionReceipts/"+directReceipt).get()).get("status"),"complete");
    assert.equal((await soloRef.get()).exists,false);
    assert.equal((await soloRef.collection("prayerRequests").get()).empty,true);
    assert.equal((await db.doc("inviteCodes/"+soloInvite).get()).exists,false);
  });
});
