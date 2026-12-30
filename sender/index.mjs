import {applicationDefault,initializeApp} from 'firebase-admin/app';
import {getFirestore,Timestamp} from 'firebase-admin/firestore';
import {getMessaging} from 'firebase-admin/messaging';
import {canNotify,delivery,localAreas,statusChanged} from './policy.mjs';

const projectId=process.env.LIFELINK_PROJECT;
if(!projectId || process.env.LIFELINK_ENABLE_DELIVERY !== 'yes'){
  throw new Error('Set LIFELINK_PROJECT and opt in to real delivery. See README.md.');
}
const app=initializeApp({projectId,credential:applicationDefault()});
const db=getFirestore(app), messaging=getMessaging(app);
const start=Timestamp.now();
const devices=db.collection('push_devices');
const get=(path,uid)=>db.collection(path).doc(uid).get();
const previous=new Map();
const report=err=>console.error('Delivery service event:',err?.code??'unavailable');
async function send(snap,kind){
  if(!snap.exists)return;
  const token=snap.get('token');
  if(typeof token!=='string')return;
  try{
    await messaging.send(delivery(token,snap.id,kind));
  }catch(err){
    if(err.code==='messaging/registration-token-not-registered'){
      await snap.ref.delete({lastUpdateTime:snap.updateTime}).catch(report);
    }else report(err);
  }
}
async function handle(snapshot){
  const a=snapshot.data();
  const prev=previous.get(snapshot.id);
  previous.set(snapshot.id,a.status);
  if(a.status==='pending' && prev===undefined && a.share==='nearby'){
    if(Date.now()-a.createdAt.toMillis()>90000)return;
    const offer=await get('sos_queue',snapshot.id);
    if(!offer.exists)return;
    const cell=offer.get('area');
    const targets=await devices.where('area','in',localAreas(cell)).get();
    for(const user of targets.docs){
      if(!user.get('updatedAt')||Date.now()-user.get('updatedAt').toMillis()>=1800000)continue;
      const [profile,job]=await Promise.all([get('users',user.id),get('sos_jobs',user.id)]);
      if(canNotify({now:Date.now(),uid:user.id,role:profile.data()?.role,area:user.get('area'),
          updated:user.get('updatedAt').toMillis(),owner:a.ownerUid,cell,assigned:job.exists})){
        if(!(await offer.ref.get()).exists)return;
        await send(user,'offer');
      }
    }
  } else if(statusChanged(prev,a.status)&&Date.now()-a.updatedAt.toMillis()<=90000){
    if(a.status==='cancelled'){
      if(a.responderUid)await send(await devices.doc(a.responderUid).get(),'status');
    } else await send(await devices.doc(a.ownerUid).get(),'status');
  }
}
const stop=db.collection('sos_alerts').where('updatedAt','>=',start).onSnapshot(s=>{
  for(const change of s.docChanges()){
    if(change.type!=='removed')handle(change.doc).catch(report);
  }
},report);
console.log('LifeLink sender listening for new demo events.');
for(const signal of ['SIGINT','SIGTERM'])process.on(signal,async()=>{
  stop();await db.terminate();process.exit(0);
});
