import http from 'node:http';
import app from '../dist/server/index.js';
const values=new Map();
const env={BUCKET:{async get(key){return values.has(key)?{json:async()=>JSON.parse(values.get(key))}:null},async put(key,value){values.set(key,value)},async delete(key){values.delete(key)},async list({prefix}){return {objects:[...values.keys()].filter(k=>k.startsWith(prefix)).map(key=>({key})),truncated:false}}}};
http.createServer(async(req,res)=>{try{const chunks=[];for await(const c of req)chunks.push(c);const request=new Request('http://localhost'+req.url,{method:req.method,headers:{...req.headers,'oai-authenticated-user-id':'preview-user'},body:['GET','HEAD'].includes(req.method)?undefined:Buffer.concat(chunks)});const result=await app.fetch(request,env);res.writeHead(result.status,Object.fromEntries(result.headers));res.end(Buffer.from(await result.arrayBuffer()));}catch{res.writeHead(500);res.end('Preview error');}}).listen(Number(process.env.PORT||3000),'0.0.0.0');
