import fs from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
const samples=JSON.parse('{'+fs.readFileSync('integration_test/tiny_languages_test.dart','utf8').split('const samples = {')[1].split('};')[0].trim().slice(0,-1)+'}');
const cat=fs.readFileSync('lib/services/tinytranslate/catalogue.dart','utf8');
const rev=cat.match(/tinyRevision = "(.*?)"/)[1];
const cache=new Map();
async function fetch(name){
 if(!cache.has(name)){
 const wasm=name.endsWith('.wasm');
 const r=await globalThis.fetch('https://raw.githubusercontent.com/dkaraush/tinytranslate/'+rev+'/'+(wasm?'web/':'models/')+name);
 if(!r.ok)throw Error(name+' '+r.status);
 const b=Buffer.from(await r.arrayBuffer());
 const hash=createHash(wasm?'sha256':'sha1');
 if(!wasm)hash.update('blob '+b.length+'\0');
 const digest=hash.update(b).digest('hex');
 if(!cat.split('"'+name+'":')[1].slice(0,115).includes(digest))throw Error(name);
 cache.set(name,wasm?b:gunzipSync(b));
 }
 return new Response(cache.get(name));
}
const sourceCode=fs.readFileSync('lib/services/tinytranslate/script.dart','utf8').split('"""')[1];
const self={};
let beam=4,html=1;
const batch=eval(sourceCode.replace('...input, 1, 4, 0','...input, html, beam, 0')+';translateBatch');
for(const code of 'th lo si et bs kk ca fi yue tl te ne mt sq ro lt uz hu gu mr cy'.split(' ')){
 for(const [source,target] of [[code,'en'],['en',code]]){
 let inputs=[...samples[source]];
 if(source==='th')inputs.push('ฉันดื่มน้ํา','ฉันดื่มน้ำทุกวัน','ฉันชอบน้ำ','น้ำ','ฉันดื่มน้ำ.');
 if(source==='lo')inputs.push('ຂ້ອຍດື່ມນ້ໍາ.');
 if(source==='si')inputs.push('මම ජලය පානය කරමි.', 'මම වතුර බොනවා', 'මම වතුර බොනවා.');
 if(target==='th')inputs.push('I drink water every day.', 'I like water.', 'Water');
 let rows=[];
 for([beam,html] of [[4,1],[4,0],[1,0],[2,0],[8,0]]){
 try{rows.push(await batch({source,target,sentences:inputs}))}catch(e){rows.push(String(e))}
 }
 console.log('RESULT '+JSON.stringify([source,target,rows]));
 }
 for(const k of cache.keys())if(k.startsWith(code+'.')||k.startsWith(code+'_'))cache.delete(k);
}
