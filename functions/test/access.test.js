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
const {family, ask} = require("../index");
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
  return request(url, init);
};
test("authenticated family access, private profiles, quotas and immutable prayers", async t => {
  const app = express();
  app.use(express.json({verify: (req, res, buf) => {req.rawBody = buf;}}));
  app.post("/family", family);
  app.post("/ask", ask);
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
    await db.doc("users/"+uid).set({name:"Member",contact:email,familyId:null,currentStreak:2,lastCheckInDate:""});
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
  const results=await Promise.all(Array.from({length:7},()=>call("ask",a.token,question)));
  assert.equal(results.filter(r=>r.status===200).length,5);
  assert.equal(results.filter(r=>r.status===429).length,2);
  assert.equal(providerCalls.length,5);
  assert.deepEqual(Object.keys(members.members[0]).sort(), ["currentStreak","lastCheckInDate","name","uid"]);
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
  assert.equal((await call("family",b.token,{action:"join",code:inviteCode})).status,404);
  // The successful join and the closed-family attempt have used two reservations.
  for (let i = 0; i < 10; i++) {
    assert.equal((await call("family",b.token,{action:"join",code:"AAAAAA"})).status,404);
  }
  assert.equal((await call("family",b.token,{action:"join",code:"AAAAAA"})).status,429);
});
