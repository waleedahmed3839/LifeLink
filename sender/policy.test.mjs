import test from 'node:test';
import assert from 'node:assert/strict';
import {canNotify,delivery,localAreas,statusChanged} from './policy.mjs';
const target={role:'responder',now:5000000,updated:4999900,uid:'a',owner:'b',cell:90010000,area:90010001,assigned:false};
test('Only active nearby responders receive requests',()=>{
  assert(canNotify(target));
  for(const invalid of [{role:'user'},{role:'admin'},{uid:'b'},{updated:3200000},{area:null},{area:90010005},{assigned:true}]){
    assert(!canNotify({...target,...invalid}));
  }
  assert.equal(localAreas(0).length,6);
  assert(localAreas(0).includes(17999));
});
test('Pin movements cannot generate duplicate status notices',()=>{
  assert(!statusChanged('accepted','accepted'));
  assert(statusChanged('pending','accepted'));
  assert(statusChanged('accepted','resolved'));
});
test('No SOS body, request ID, name or coordinates in push data',()=>{
  const out=delivery('test','a','status');
  assert.deepEqual(out.data,{kind:'status',recipient:'a'});
  assert(!out.notification);
  assert.throws(()=>delivery('test','a','fake'));
});
