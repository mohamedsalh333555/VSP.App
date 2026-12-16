import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { privacyEnvelope } from '../../supabase/functions/fcm_push/privacy_envelope.ts';
const user='a00f7000-bb11-4fe0-8133-911111111111';
const booking='a00f7000-bb11-4fe0-8133-922222222222';
const note='a00f7000-bb11-4fe0-8133-933333333333';
const tournament='a00f7000-bb11-4fe0-8133-944444444444';
const team='a00f7000-bb11-4fe0-8133-955555555555';

test('generic lock screen and exactly the minimum allowlisted data, with real routing shapes', () => {
  const v=privacyEnvelope({user_id:user.toUpperCase(),id:note,type:'RESCHEDULE_REQUEST',
    title:'private-title',body:'private-body',message:'refund 105 EGP',sender:'private-profile',
    booking_id:booking,metadata:{tournament_id:tournament,teamId:team,email:'private-contact'}});
  assert.deepEqual(v,{userId:user,notification:{title:'VSP',body:'Open VSP to see your update. افتح VSP لمراجعة التنبيه.'},data:{
    click_action:'FLUTTER_NOTIFICATION_CLICK',type:'reschedule_request',notification_id:note,
    recipient_user_id:user,bookingId:booking,tournamentId:tournament,championship_id:tournament,teamId:team
  }});
});
test('invalid identifiers, arbitrary category and nested fields never cross the FCM boundary', () => {
  const v=privacyEnvelope({userId:user,id:'invoice-reference',type:'refund private value',
    booking_id:{toString:()=>booking},bookingId:'phone',metadata:{teamId:'private name',notes:'sensitive',tournamentId:tournament}});
  assert.equal(v.data.type,'info'); assert.equal(v.data.notification_id,''); assert.equal(v.data.bookingId,'');
  assert.equal(v.data.teamId,''); assert.equal(v.data.tournamentId,tournament); assert.equal(Object.keys(v.data).length,8);
});
test('matching owner aliases accepted, missing, invalid or conflicting recipients dropped', () => {
  assert.equal(privacyEnvelope({user_id:user,userId:user.toUpperCase()}).userId,user);
  for(const p of [null,[],{}, {user_id:'phone'}, {user_id:user,userId:team}, {user_id:user,userId:'invalid'}]) {
    assert.equal(privacyEnvelope(p),null);
  }
});
test('retired subscription never deep-links; chat and reschedule aliases still route', () => {
  const v=privacyEnvelope({user_id:user,type:'subscription',booking_id:booking,metadata:{tournament_id:tournament,teamId:team}});
  assert.equal(v.data.type,'subscription'); assert.equal(v.data.bookingId,'');
  assert.equal(v.data.teamId,''); assert.equal(v.data.tournamentId,'');
  for(const type of ['chat','booking_reschedule_request','reschedule_requested']) {
    assert.equal(privacyEnvelope({user_id:user,type,bookingId:booking}).data.type,type);
  }
});
test('dispatch uses only the envelope and unregistered cleanup stays within recipient account', async () => {
  const stage=await readFile(new URL('../../supabase/functions/fcm_push/index.ts',import.meta.url),'utf8');
  assert.match(stage,/privacyEnvelope\(payload\?\.record \?\? payload\)/);
  assert.match(stage,/notification,\s*data,/);
  assert.match(stage,/\.delete\(\)\.eq\("user_id", userId\)\.in\("token", invalidTokens\)/);
  assert.doesNotMatch(stage,/record\.(title|body|message)|\.delete\(\)\.in\("token"/);
});
