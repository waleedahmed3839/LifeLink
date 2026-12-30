import {initializeTestEnvironment,assertFails,assertSucceeds} from '@firebase/rules-unit-testing';
import {query,where,limit,doc,getDoc,getDocs,collection,setDoc,updateDoc,deleteDoc,writeBatch,runTransaction,serverTimestamp,deleteField,GeoPoint,Timestamp,setLogLevel} from 'firebase/firestore';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';

setLogLevel('error');
const env=await initializeTestEnvironment({
  projectId:'demo-lifelink',
  firestore:{host:'127.0.0.1',port:8797,rules:readFileSync('firestore.rules','utf8')}
});
const dbFor=(id,verified=true)=>env.authenticatedContext(id,{email_verified:verified,email:id+'@example.org'}).firestore();
const db=dbFor('alice'), bob=dbFor('bob'), unverified=dbFor('eve',false);
const pointer=(client,uid='alice')=>doc(client,'sos_active',uid);
const ticket=(client,id)=>doc(client,'sos_alerts',id);
const fresh=()=>doc(collection(db,'sos_alerts')).id;
const request=(uid='alice')=>({ownerUid:uid,category:'fire',status:'pending',location:new GeoPoint(10,20),
  measuredAt:Timestamp.now(),createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
const link=(id)=>({requestId:id,category:'fire',createdAt:serverTimestamp()});
function create(client,id,uid='alice',changes={},index={}) {
  const batch=writeBatch(client);
  batch.set(ticket(client,id),{...request(uid),...changes});
  batch.set(pointer(client,uid),{...link(id),...index});
  return batch.commit();
}
const cancel=()=>({status:'cancelled',location:deleteField(),measuredAt:deleteField(),updatedAt:serverTimestamp()});
try {
  await env.clearFirestore();
  const id=fresh();
  await assertSucceeds(getDoc(pointer(db)));
  await assertFails(getDoc(pointer(env.unauthenticatedContext().firestore())));
  await assertFails(create(unverified,fresh(),'eve'));
  await assertFails(create(bob,fresh()));
  await assertFails(setDoc(ticket(db,id),request()));
  await assertFails(setDoc(pointer(db),link(id)));
  for(const invalid of [{ownerUid:'bob'},{status:'accepted'},{extra:true},
      {category:'invalid'},{location:'invalid'}, {measuredAt:Timestamp.fromMillis(Date.now()-135000)},
      {measuredAt:Timestamp.fromMillis(Date.now()+90000)}]){
    await assertFails(create(db,id,'alice',invalid));
  }
  await assertFails(create(db,id,'alice',{}, {category:'other'}));
  await assertFails(create(db,id,'alice',{}, {requestId:fresh()}));
  await assertSucceeds(runTransaction(db,async tx=>{
    assert.equal((await tx.get(pointer(db))).exists(),false);
    tx.set(ticket(db,id),request()); tx.set(pointer(db),link(id));
  }));
  assert.equal((await getDoc(pointer(db))).data().requestId,id);
  assert.equal((await getDoc(ticket(db,id))).data().status,'pending');
  await assertFails(getDoc(ticket(bob,id)));
  await assertFails(getDoc(pointer(bob)));
  await assertFails(getDocs(collection(db,'sos_alerts')));
  await assertFails(create(db,fresh()));
  await assertFails(updateDoc(ticket(db,id),{status:'accepted'}));
  await assertFails(deleteDoc(ticket(db,id)));
  await assertFails(deleteDoc(pointer(db)));
  await assertFails(updateDoc(ticket(db,id),cancel()));
  for(const extra of [{ownerUid:'bob'},{location:new GeoPoint(10,21)},{category:'other'}]){
    const bad=writeBatch(db);
    bad.update(ticket(db,id),{...cancel(),...extra});bad.delete(pointer(db));
    await assertFails(bad.commit());
  }
  await assertSucceeds(runTransaction(db,async tx=>{
    assert.equal((await tx.get(pointer(db))).data().requestId,id);
    tx.update(ticket(db,id),cancel());tx.delete(pointer(db));
  }));
  const closed=(await getDoc(ticket(db,id))).data();
  assert.equal(closed.status,'cancelled');
  assert(!('location' in closed) && !('measuredAt' in closed));
  assert(!(await getDoc(pointer(db))).exists());
  await assertSucceeds(create(db,fresh()));
  // Step 6. Provisioned with admin privileges only in the local emulator.
  const maya=dbFor('maya'), ari=dbFor('ari'), sam=dbFor('sam'), nina=dbFor('nina');
  const offer=(client,id)=>doc(client,'sos_queue',id);
  const job=(client,uid)=>doc(client,'sos_jobs',uid);
  const profile=(client,uid)=>doc(client,'users',uid);
  await env.withSecurityRulesDisabled(async ctx=>{
    for(const uid of ['maya','ari','sam','nina']){
      await setDoc(profile(ctx.firestore(),uid),{uid,role:uid==='nina'?'user':'responder',displayName:uid,
        email:uid+'@example.org',createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
    }
  });
  await assertFails(updateDoc(profile(nina,'nina'),{role:'responder',updatedAt:serverTimestamp()}));
  await assertSucceeds(updateDoc(profile(nina,'nina'),{displayName:'Test',updatedAt:serverTimestamp()}));
  const contact=doc(nina,'users/nina/contacts/test');
  await assertSucceeds(setDoc(contact,{ownerUid:'nina',name:'Test',relationship:'Friend',
    phone:'1234567',isPrimary:true,createdAt:serverTimestamp(),updatedAt:serverTimestamp()}));
  await assertFails(getDoc(doc(ari,'users/nina/contacts/test')));
  const posted=(client,uid,id,extra={})=>{
    const b=writeBatch(client);
    b.set(ticket(client,id),{...request(uid),share:'nearby'});
    b.set(pointer(client,uid),link(id));
    b.set(offer(client,id),{area:90010000,category:'fire',createdAt:serverTimestamp(),...extra});
    return b.commit();
  };
  const take=(client,uid,id,override={})=>runTransaction(client,async t=>{
    const work=await t.get(job(client,uid));
    const available=await t.get(offer(client,id));
    if(work.exists()||!available.exists())throw new Error('unavailable');
    t.update(ticket(client,id),{status:'accepted',responderUid:uid,responderName:uid,
      acceptedAt:serverTimestamp(),updatedAt:serverTimestamp(),...override});
    t.delete(offer(client,id));t.set(job(client,uid),{requestId:id});
  });
  const finish=(client,id,uid,who,done)=>runTransaction(client,async t=>{
    await t.get(ticket(client,id));
    t.update(ticket(client,id),{...cancel(),status:done?'resolved':'cancelled'});
    t.delete(pointer(client,uid));if(who)t.delete(job(client,who));else t.delete(offer(client,id));
  });
  const a=fresh(), b=fresh();
  await assertFails(posted(maya,'maya',a,{ownerUid:'maya'}));
  await assertFails(posted(maya,'maya',a,{location:new GeoPoint(0,0)}));
  await assertFails(create(maya,a,'maya',{share:'nearby'}));
  await assertSucceeds(posted(maya,'maya',a));
  await assertSucceeds(posted(nina,'nina',b));
  const queue=c=>query(collection(c,'sos_queue'),where('area','in',[90010000,90010001]),limit(50));
  await assertFails(getDocs(queue(nina)));
  await assertFails(getDocs(collection(ari,'sos_queue')));
  await assertFails(getDoc(job(sam,'ari')));
  await assertFails(getDocs(query(collection(ari,'sos_queue'),limit(51))));
  await assertFails(getDocs(queue(dbFor('sam',false))));
  assert.equal((await getDocs(queue(ari))).size,2);
  await assertFails(getDoc(ticket(ari,a)));
  await assertFails(getDoc(ticket(ari,(await getDoc(pointer(db))).data().requestId)));
  await assertFails(take(maya,'maya',a));
  await assertFails(take(ari,'ari',a,{responderName:'fake'}));
  await assertFails(take(ari,'ari',a,{category:'medical'}));
  await assertFails(deleteDoc(offer(ari,a)));
  await assertFails(setDoc(job(ari,'ari'),{requestId:a}));
  await assertFails(updateDoc(ticket(ari,a),{status:'accepted',responderUid:'ari',responderName:'ari',acceptedAt:serverTimestamp(),updatedAt:serverTimestamp()}));
  await assertSucceeds(take(ari,'ari',a));
  assert.equal((await getDoc(ticket(maya,a))).data().responderName,'ari');
  assert.equal((await getDoc(ticket(ari,a))).data().status,'accepted');
  assert(!(await getDoc(offer(sam,a))).exists());
  await assertFails(getDoc(ticket(sam,a)));
  await assertFails(deleteDoc(job(ari,'ari')));
  await assertFails(deleteDoc(pointer(maya,'maya')));
  await assertFails(finish(ari,a,'maya','ari',false));
  await assertFails(finish(maya,a,'maya','ari',true));
  await assertSucceeds(finish(ari,a,'maya','ari',true));
  assert(!(await getDoc(job(ari,'ari'))).exists());
  assert(!(await getDoc(pointer(maya,'maya'))).exists());
  const done=(await getDoc(ticket(maya,a))).data();
  assert(done.status==='resolved' && !('location' in done));
  await assertFails(getDoc(ticket(ari,a)));
  const race=await Promise.allSettled([take(ari,'ari',b),take(sam,'sam',b)]);
  assert.equal(race.filter(r=>r.status==='fulfilled').length,1);
  const winner=(await getDoc(ticket(nina,b))).data().responderUid;
  await assertSucceeds(finish(nina,b,'nina',winner,false));
  assert(!(await getDoc(job(winner==='ari'?ari:sam,winner))).exists());
  assert.equal((await getDoc(ticket(nina,b))).data().status,'cancelled');
  const c=fresh();
  await assertSucceeds(posted(nina,'nina',c));
  await assertSucceeds(finish(nina,c,'nina',null,false));
  assert(!(await getDoc(offer(ari,c))).exists());
  const expired=fresh();
  await assertSucceeds(posted(nina,'nina',expired));
  await env.withSecurityRulesDisabled(async ctx=>{
    await updateDoc(ticket(ctx.firestore(),expired),{createdAt:Timestamp.fromMillis(Date.now()-31*60000)});
  });
  await assertFails(take(ari,'ari',expired));
  await assertSucceeds(finish(nina,expired,'nina',null,false));
  const old=fresh();
  await assertSucceeds(posted(nina,'nina',old));
  await assertSucceeds(take(sam,'sam',old));
  await env.withSecurityRulesDisabled(async ctx=>{
    await updateDoc(profile(ctx.firestore(),'sam'),{role:'user'});
  });
  await assertFails(getDoc(ticket(sam,old)));
  await assertFails(getDoc(job(sam,'sam')));
  await assertSucceeds(finish(nina,old,'nina','sam',false));
  const op=dbFor('operator'), pat=dbFor('pat');
  await env.withSecurityRulesDisabled(async ctx=>{
    const d=ctx.firestore();
    for(const [uid,role] of [['operator','admin'],['pat','user']]){
      await setDoc(profile(d,uid),{uid,role,displayName:uid,email:uid+'@example.org',createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
    }
  });
  const form=c=>doc(c,'responder_applications','pat');
  const applicant={name:'pat',email:'pat@example.org',createdAt:serverTimestamp(),state:'pending'};
  const promote={role:'responder',updatedAt:serverTimestamp()};
  const approve={state:'approved',reviewedAt:serverTimestamp()};
  await assertFails(updateDoc(profile(op,'pat'),promote));
  await assertSucceeds(setDoc(form(pat),applicant));
  await assertFails(getDoc(form(ari)));
  await assertFails(updateDoc(form(pat),approve));
  await assertFails(updateDoc(profile(pat,'pat'),promote));
  await assertFails(updateDoc(form(op),approve));
  const grant=writeBatch(op);grant.update(form(op),approve);grant.update(profile(op,'pat'),promote);
  await assertSucceeds(grant.commit());
  assert.equal((await getDoc(profile(pat,'pat'))).data().role,'responder');
  const live=fresh();
  await assertSucceeds(posted(nina,'nina',live));
  const pin=()=>({location:new GeoPoint(10.02,20.02),measuredAt:Timestamp.now(),updatedAt:serverTimestamp()});
  await assertFails(updateDoc(ticket(nina,live),pin()));
  await assertSucceeds(getDocs(query(collection(op,'sos_queue'),limit(50))));
  await assertFails(getDoc(ticket(op,live)));
  await assertSucceeds(take(pat,'pat',live));
  await assertFails(updateDoc(ticket(pat,live),pin()));
  await assertFails(updateDoc(ticket(nina,live),{...pin(),category:'other'}));
  await assertSucceeds(updateDoc(ticket(nina,live),pin()));
  assert.equal((await getDoc(ticket(pat,live))).data().location.latitude,10.02);
  const history=c=>query(collection(c,'sos_alerts'),where('ownerUid','==','nina'),limit(50));
  await assertSucceeds(getDocs(history(nina)));
  await assertFails(getDocs(history(op)));
  await assertFails(getDocs(history(pat)));
  await assertFails(getDocs(query(collection(nina,'sos_alerts'),limit(50))));
  await assertSucceeds(finish(pat,live,'nina','pat',true));
  await assertFails(updateDoc(ticket(nina,live),pin()));
  const token=c=>doc(c,'push_devices','nina');
  const device={token:'a'.repeat(50),area:null,updatedAt:serverTimestamp()};
  await assertSucceeds(setDoc(token(nina),device));
  await assertFails(setDoc(token(nina),{...device,area:123}));
  await assertFails(getDoc(token(ari)));
  await assertFails(getDoc(token(op)));
  await assertSucceeds(deleteDoc(token(nina)));
  const report=(c,id)=>doc(c,'community_reports',id);
  const areaReport=fresh();
  const post=(id,change={})=>{
    const batch=writeBatch(nina);batch.set(report(nina,id),{kind:'flood',area:1,createdAt:serverTimestamp(),...change});
    batch.set(doc(nina,'report_keys','nina'),{id});return batch.commit();
  };
  await assertFails(post(fresh(),{ownerUid:'nina'}));
  await assertSucceeds(post(areaReport));
  await assertFails(post(fresh()));
  await assertFails(deleteDoc(report(ari,areaReport)));
  await assertFails(getDoc(report(unverified,areaReport)));
  await assertSucceeds(deleteDoc(report(op,areaReport)));
  const again=fresh(); await assertSucceeds(post(again));
  await assertSucceeds(deleteDoc(report(nina,again)));
  console.log('PASS: live GPS, personal history, private push devices, moderator removal, verified application review, constrained admin access.');
  console.log('PASS: expired alerts, bounded responder lists and revoked responder access.');
  console.log('PASS: protected queue, role restrictions, profile and contact regression, single winner, concurrent acceptance, owner cancellation, responder closure and private Step 5 records.');
  console.log('PASS: verified ownership, create/cancel transactions, timestamps, one active request, no forged status, no partial writes, location removal, new request.');
} finally {
  await env.cleanup();
}
