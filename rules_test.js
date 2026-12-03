const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const fs=require('fs');
const {doc,setDoc,getDoc,updateDoc,deleteDoc,addDoc,collection,serverTimestamp,getCountFromServer,collectionGroup,getDocs}=require('firebase/firestore');
let pass=0,fail=0;
async function t(name,p,ok){try{ if(ok) await assertSucceeds(p()); else await assertFails(p()); pass++; console.log('PASS',name);}catch(e){fail++;console.log('FAIL',name,e.message.slice(0,100));}}
(async()=>{
const env=await initializeTestEnvironment({projectId:'wasl-test',firestore:{rules:fs.readFileSync('firestore.rules','utf8'),host:'127.0.0.1',port:18080}});
const ts=serverTimestamp;
await env.withSecurityRulesDisabled(async c=>{const d=c.firestore();
 await setDoc(doc(d,'users/alice'),{name:'Alice A',createdAt:new Date()});
 await setDoc(doc(d,'users/bob'),{name:'Bob B',createdAt:new Date()});
 await setDoc(doc(d,'users/root'),{name:'Admin',role:'admin',createdAt:new Date()});
 await setDoc(doc(d,'problems/p1'),{title:'عطل في المياه',category:'home',authorId:'alice',authorName:'Alice A',status:'open',createdAt:new Date(),keywords:['مياه']});
 await setDoc(doc(d,'problems/p1/solutions/s1'),{text:'اتصل بالشركة',authorId:'bob',authorName:'Bob B',createdAt:new Date()});
});
const A=env.authenticatedContext('alice').firestore(), B=env.authenticatedContext('bob').firestore(), R=env.authenticatedContext('root').firestore(), N=env.unauthenticatedContext().firestore(), C=env.authenticatedContext('carol').firestore();
// users
await t('carol creates own user doc (no role)',()=>setDoc(doc(C,'users/carol'),{name:'Carol C',createdAt:ts()}),true);
await t('create own user doc WITH role admin',()=>setDoc(doc(env.authenticatedContext('dave').firestore(),'users/dave'),{name:'Dave D',role:'admin',createdAt:ts()}),false);
await t('create own doc with role user',()=>setDoc(doc(env.authenticatedContext('erin').firestore(),'users/erin'),{name:'Erin E',role:'user',createdAt:ts()}),false);
await t('create someone elses user doc',()=>setDoc(doc(C,'users/zed'),{name:'Zed Z',createdAt:ts()}),false);
await t('self-promote update role admin',()=>updateDoc(doc(A,'users/alice'),{role:'admin'}),false);
await t('update own name',()=>updateDoc(doc(A,'users/alice'),{name:'Alice Z'}),true);
await t('update another user name',()=>updateDoc(doc(A,'users/bob'),{name:'Hacked'}),false);
await t('update own createdAt',()=>updateDoc(doc(A,'users/alice'),{createdAt:new Date()}),false);
await t('read other user doc',()=>getDoc(doc(A,'users/bob')),false);
await t('read own user doc',()=>getDoc(doc(A,'users/alice')),true);
await t('delete own user doc',()=>deleteDoc(doc(A,'users/alice')),false);
await t('unauth read problems',()=>getDoc(doc(N,'problems/p1')),false);
await t('unauth write problem',()=>setDoc(doc(N,'problems/x'),{title:'abc'}),false);
await t('signed-in read problems',()=>getDoc(doc(B,'problems/p1')),true);
// problems
const good=(uid,name)=>({title:'مشكلة جديدة',details:'تفاصيل',category:'gov',area:'القاهرة',authorId:uid,authorName:name,status:'open',createdAt:ts(),keywords:['مشكلة']});
await t('create valid problem',()=>setDoc(doc(B,'problems/p2'),good('bob','Bob B')),true);
await t('create problem as other author',()=>setDoc(doc(B,'problems/p3'),good('alice','Alice A')),false);
await t('create problem spoofed authorName',()=>setDoc(doc(B,'problems/p4'),good('bob','Alice A')),false);
await t('create problem status solved',()=>setDoc(doc(B,'problems/p5'),{...good('bob','Bob B'),status:'solved'}),false);
await t('create problem extra field hidden:false',()=>setDoc(doc(B,'problems/p6'),{...good('bob','Bob B'),hidden:false}),false);
await t('create problem title too long',()=>setDoc(doc(B,'problems/p7'),{...good('bob','Bob B'),title:'x'.repeat(130)}),false);
await t('create problem details too long',()=>setDoc(doc(B,'problems/p8'),{...good('bob','Bob B'),details:'x'.repeat(2100)}),false);
await t('create problem bad category',()=>setDoc(doc(B,'problems/p9'),{...good('bob','Bob B'),category:'zzz'}),false);
await t('author updates status',()=>updateDoc(doc(A,'problems/p1'),{status:'reviewing'}),true);
await t('non-author updates status (moderate)',()=>updateDoc(doc(B,'problems/p1'),{status:'solved'}),false);
await t('author changes authorId',()=>updateDoc(doc(A,'problems/p1'),{authorId:'bob'}),false);
await t('author changes createdAt',()=>updateDoc(doc(A,'problems/p1'),{createdAt:new Date()}),false);
await t('author adds arbitrary field',()=>updateDoc(doc(A,'problems/p1'),{featured:true}),false);
await t('non-author deletes problem',()=>deleteDoc(doc(B,'problems/p1')),false);
await t('normal user deletes other post (moderation)',()=>deleteDoc(doc(C,'problems/p1')),false);
await t('admin deletes problem',()=>deleteDoc(doc(R,'problems/p2')),true);
await t('author deletes own problem',()=>setDoc(doc(A,'problems/pa'),good('alice','Alice Z')).then(()=>deleteDoc(doc(A,'problems/pa'))),true);
// solutions
await t('create valid solution',()=>setDoc(doc(C,'problems/p1/solutions/s2'),{text:'حل كويس',authorId:'carol',authorName:'Carol C',createdAt:ts()}),true);
await t('create solution as someone else',()=>setDoc(doc(C,'problems/p1/solutions/s3'),{text:'حل كويس',authorId:'bob',authorName:'Bob B',createdAt:ts()}),false);
await t('create solution on missing problem',()=>setDoc(doc(C,'problems/nope/solutions/s3'),{text:'حل كويس',authorId:'carol',authorName:'Carol C',createdAt:ts()}),false);
await t('edit solution of another',()=>updateDoc(doc(A,'problems/p1/solutions/s1'),{text:'x'}),false);
await t('delete other solution',()=>deleteDoc(doc(A,'problems/p1/solutions/s1')),false);
await t('admin deletes solution',()=>deleteDoc(doc(R,'problems/p1/solutions/s1')),true);
// votes
await t('vote as self',()=>setDoc(doc(C,'problems/p1/solutions/s2/votes/carol'),{createdAt:ts()}),true);
await t('vote as other uid',()=>setDoc(doc(C,'problems/p1/solutions/s2/votes/alice'),{createdAt:ts()}),false);
// notifications
const nt=(uid,type,extra={})=>({type,text:'حل جديد',problemId:'p1',fromUid:uid,read:false,createdAt:ts(),...extra});
await t('notify problem author of solution',()=>setDoc(doc(C,'users/alice/notifications/n1'),nt('carol','solution')),true);
await t('notify random user',()=>setDoc(doc(C,'users/bob/notifications/n2'),nt('carol','solution')),false);
await t('notify with spoofed fromUid',()=>setDoc(doc(C,'users/alice/notifications/n3'),nt('bob','solution')),false);
await t('read others notifications',()=>getDoc(doc(C,'users/alice/notifications/n1')),false);
await t('owner reads notification',()=>getDoc(doc(A,'users/alice/notifications/n1')),true);
await t('owner marks read',()=>updateDoc(doc(A,'users/alice/notifications/n1'),{read:true}),true);
await t('owner edits notification text',()=>updateDoc(doc(A,'users/alice/notifications/n1'),{text:'x'}),false);
// reports
await t('create report',()=>setDoc(doc(C,'reports/r1'),{problemId:'p1',reporter:'carol',reason:'spam',createdAt:ts()}),true);
await t('normal user reads reports',()=>getDoc(doc(C,'reports/r1')),false);
await t('admin reads reports',()=>getDoc(doc(R,'reports/r1')),true);
// stats
await t('count problems',()=>getCountFromServer(collection(B,'problems')),true);
await t('count solutions group',()=>getCountFromServer(collectionGroup(B,'solutions')),true);
await t('list all users',()=>getDocs(collection(B,'users')),false);
await t('unknown collection',()=>getDoc(doc(A,'secret/x')),false);
console.log(`RESULT pass=${pass} fail=${fail}`);
await env.cleanup(); process.exit(fail?1:0);
})();
